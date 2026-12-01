import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../services/pulse_analytics_service.dart';
import '../utils/url_utils.dart';
import 'glass_mosaic_texture.dart';

class ChampionSpotlightDialog extends StatefulWidget {
  final int initialRank;

  const ChampionSpotlightDialog({super.key, this.initialRank = 1});

  @override
  State<ChampionSpotlightDialog> createState() => _ChampionSpotlightDialogState();
}

class _ChampionSpotlightDialogState extends State<ChampionSpotlightDialog> {
  late int _selectedRank;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _shoutoutController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  
  String _selectedCategory = 'Music';
  final String _selectedLinkType = 'web';
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  bool _isUploading = false;
  String? _errorMessage;
  Set<int> _occupiedRanks = {};
  StreamSubscription<DatabaseEvent>? _spotlightSub;

  final List<String> _categories = ['Music', 'Game', 'App', 'Project', 'Shop', 'Social'];

  @override
  void initState() {
    super.initState();
    _selectedRank = widget.initialRank;
    _spotlightSub = PulseAnalyticsService().getTop3SpotlightsStream().listen((event) {
      final Set<int> occupied = {};
      final raw = event.snapshot.value;
      if (raw is Map) {
        final rootMap = Map<String, dynamic>.from(raw);
        for (int r = 1; r <= 3; r++) {
          final key = 'rank_$r';
          if (rootMap[key] is Map) {
            final item = Map<String, dynamic>.from(rootMap[key] as Map);
            if (PulseAnalyticsService.isSpotlightActive(item)) {
              occupied.add(r);
            }
          }
        }
      }
      if (mounted) {
        setState(() {
          _occupiedRanks = occupied;
          if (_occupiedRanks.contains(_selectedRank)) {
            final open = [1, 2, 3].where((r) => !_occupiedRanks.contains(r));
            if (open.isNotEmpty) {
              _selectedRank = open.first;
            }
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _spotlightSub?.cancel();
    _titleController.dispose();
    _shoutoutController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  String get _currentPrice => _selectedRank == 1 ? '\$5' : '\$2.5';

  Future<void> _pickImage() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (photo != null) {
        setState(() {
          _selectedImage = photo;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = "Could not open photo picker: $e");
    }
  }

  Future<String> _uploadToCloudinaryOrBase64(XFile file) async {
    try {
      final Uri uri = Uri.parse('https://api.cloudinary.com/v1_1/dmqceqtbw/image/upload');
      final presets = ['squad_wallpapers', 'ml_default', 'unsigned_preset', 'preset_1'];
      
      for (final preset in presets) {
        try {
          final request = http.MultipartRequest('POST', uri)
            ..fields['upload_preset'] = preset
            ..files.add(await http.MultipartFile.fromPath('file', file.path));

          final streamedResponse = await request.send().timeout(const Duration(seconds: 6));
          if (streamedResponse.statusCode == 200) {
            final respStr = await streamedResponse.stream.bytesToString();
            final Map<String, dynamic> data = json.decode(respStr);
            final String? url = data['secure_url'] as String?;
            if (url != null && url.isNotEmpty) {
              return url;
            }
          }
        } catch (_) {}
      }
    } catch (_) {}

    try {
      final bytes = await file.readAsBytes();
      final base64String = base64Encode(bytes);
      return 'data:image/jpeg;base64,$base64String';
    } catch (_) {
      return 'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png';
    }
  }

  void _submitPaidSpotlightByEmail() async {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _errorMessage = "Please enter your project name!");
      return;
    }
    if (_occupiedRanks.contains(_selectedRank)) {
      setState(() => _errorMessage = "Spot #$_selectedRank is currently occupied. Please choose an open spot!");
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    try {
      String uploadedUrl = 'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png';
      if (_selectedImage != null) {
        uploadedUrl = await _uploadToCloudinaryOrBase64(_selectedImage!);
      }

      final String title = _titleController.text.trim();
      final String shoutout = _shoutoutController.text.trim();
      final String link = formatWebsiteUrl(_linkController.text);

      // Never put raw base64 data URIs into a mailto: body (causes giant garbled text).
      final String emailImageLine = uploadedUrl.startsWith('data:image')
          ? "Artwork: Uploaded in app (please attach your image to this email as backup)"
          : "Image URL: $uploadedUrl";

      final String emailSubject = Uri.encodeComponent(
        "Spotlight Booking Spot #$_selectedRank ($_currentPrice USD) - $title",
      );
      final String emailBody = Uri.encodeComponent(
        "Hey My Squad Team!\n\n"
        "I want to book Spotlight Spot #$_selectedRank ($_currentPrice USD) for my project.\n\n"
        "Project Title: $title\n"
        "Category: $_selectedCategory\n"
        "Pitch: ${shoutout.isNotEmpty ? shoutout : 'Featured on My Squad Spotlight'}\n"
        "Link: ${link.isNotEmpty ? link : 'N/A'}\n"
        "$emailImageLine\n\n"
        "Please reply with your PayPal account details so I can complete payment within 1 hour. Thanks!",
      );

      final Uri mailtoUri = Uri.parse(
        "mailto:my.squad.global@gmail.com?subject=$emailSubject&body=$emailBody",
      );

      bool launched = false;
      try {
        launched = await launchUrl(mailtoUri, mode: LaunchMode.externalApplication);
      } catch (_) {
        launched = false;
      }

      if (!mounted) return;
      setState(() => _isUploading = false);

      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text("❌ Could not open email app. Please email my.squad.global@gmail.com first."),
          ),
        );
        return;
      }

      await _showPayPalPaymentConfirmationDialog(
        title: title,
        shoutout: shoutout,
        link: link,
        uploadedUrl: uploadedUrl,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _errorMessage = "Submission error: $e";
        });
      }
    }
  }

  Future<void> _showPayPalPaymentConfirmationDialog({
    required String title,
    required String shoutout,
    required String link,
    required String uploadedUrl,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (confirmCtx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.amber.withValues(alpha: 0.45), width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.hourglass_top_rounded, color: Colors.amber, size: 24),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                "1-Hour PayPal Payment",
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Once you send your booking email for Spotlight #$_selectedRank ($_currentPrice USD), please pay within 1 hour via PayPal to the account sent in our email reply.",
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: const Text(
                "⚠️ If payment is not sent within 1 hour, your posting will be manually removed and the spot will become available again.",
                style: TextStyle(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.w700, height: 1.35),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Don't have the money ready to send within the hour? You can stop posting here.",
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(confirmCtx).pop(false),
            child: const Text(
              "Stop Posting",
              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w800),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(confirmCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(
              "Post & Pay in 1 Hr",
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      messenger.showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF334155),
          content: Text("Spotlight post cancelled — nothing was published."),
        ),
      );
      if (mounted) navigator.pop();
      return;
    }

    try {
      await PulseAnalyticsService().bookPaidSpotlight(
        rank: _selectedRank,
        projectTitle: title,
        projectCategory: _selectedCategory,
        imageUrl: uploadedUrl,
        linkUrl: link,
        shoutout: shoutout.isNotEmpty ? shoutout : "Featured on My Squad Spotlight",
        linkType: _selectedLinkType,
        mpesaRef: "EMAIL_BOOKING",
      );

      messenger.showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 5),
          content: Text(
            "✅ Spotlight #$_selectedRank posted! Pay $_currentPrice USD via PayPal within 1 hr (check our email reply) or it will be removed.",
          ),
        ),
      );
      if (mounted) navigator.pop();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text("❌ Spotlight post failed: $e"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color rankThemeColor = _selectedRank == 1
        ? Colors.amber
        : (_selectedRank == 2 ? const Color(0xFF38BDF8) : const Color(0xFF22BDB5));

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: rankThemeColor.withValues(alpha: 0.5), width: 1.5),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: GlassMosaicOverlay(
                    variant: _selectedRank,
                    theme: _selectedRank == 1 ? GlassMosaicTheme.goldAmber : GlassMosaicTheme.cyanTeal,
                    opacityMultiplier: 0.85,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: rankThemeColor.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.rocket_launch_rounded, color: rankThemeColor, size: 36),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                "FEATURE IN SPOTLIGHT 🔥",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Feature your song, app, or project globally for 24 hours!",
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        const Text(
                          "SELECT SPOTLIGHT TIER:",
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: _buildTierChip(1, "SPOT #1", "\$5 USD")),
                            const SizedBox(width: 8),
                            Expanded(child: _buildTierChip(2, "SPOT #2", "\$2.5 USD")),
                            const SizedBox(width: 8),
                            Expanded(child: _buildTierChip(3, "SPOT #3", "\$2.5 USD")),
                          ],
                        ),
                        const SizedBox(height: 20),

                        _buildLabel("PROJECT / TRACK / APP NAME"),
                        TextField(
                          controller: _titleController,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          decoration: _inputDecoration("e.g. PULSE Afrobeat Single"),
                        ),
                        const SizedBox(height: 14),

                        _buildLabel("CATEGORY"),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCategory,
                              dropdownColor: const Color(0xFF1E293B),
                              isExpanded: true,
                              style: const TextStyle(color: Colors.white, fontSize: 14),
                              items: _categories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedCategory = val);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        _buildLabel("FEATURED ARTWORK / LOGO (OPTIONAL)"),
                        GestureDetector(
                          onTap: _isUploading ? null : _pickImage,
                          child: Container(
                            height: 120,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: rankThemeColor.withValues(alpha: 0.4), width: 1.5),
                              image: _selectedImage != null
                                  ? DecorationImage(
                                      image: FileImage(File(_selectedImage!.path)),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: _selectedImage == null
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_photo_alternate_rounded, color: rankThemeColor, size: 32),
                                      const SizedBox(height: 6),
                                      Text(
                                        "TAP TO SELECT FEATURED IMAGE",
                                        style: TextStyle(color: rankThemeColor, fontWeight: FontWeight.bold, fontSize: 11),
                                      ),
                                    ],
                                  )
                                : Container(
                                    alignment: Alignment.topRight,
                                    padding: const EdgeInsets.all(8),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                                      child: const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        _buildLabel("SHORT PITCH / DESCRIPTION"),
                        TextField(
                          controller: _shoutoutController,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          decoration: _inputDecoration("e.g. Listen now on Spotify! Drop a review 🎶"),
                        ),
                        const SizedBox(height: 14),

                        _buildLabel("WEBSITE / SPOTIFY / PLAY STORE LINK"),
                        TextField(
                          controller: _linkController,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          keyboardType: TextInputType.url,
                          decoration: _inputDecoration("https://spotify.com/..."),
                        ),

                        if (_errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],

                        const SizedBox(height: 22),

                        ElevatedButton.icon(
                          onPressed: _isUploading ? null : _submitPaidSpotlightByEmail,
                          icon: const Icon(Icons.email_rounded, color: Colors.black, size: 20),
                          label: Text(
                            "EMAIL TO FEATURE PROJECT ($_currentPrice USD) 🚀",
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 13),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: rankThemeColor,
                            minimumSize: const Size(double.infinity, 52),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Cancel", style: TextStyle(color: Colors.white38, fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTierChip(int rank, String label, String price) {
    final bool isOccupied = _occupiedRanks.contains(rank);
    final bool isSelected = _selectedRank == rank && !isOccupied;
    final Color color = rank == 1 ? Colors.amber : (rank == 2 ? const Color(0xFF38BDF8) : const Color(0xFF22BDB5));

    return GestureDetector(
      onTap: isOccupied
          ? () => setState(() => _errorMessage = "Spot #$rank is currently occupied. Pick an open spot!")
          : () => setState(() {
                _selectedRank = rank;
                _errorMessage = null;
              }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isOccupied
              ? Colors.white.withValues(alpha: 0.04)
              : (isSelected ? color : Colors.black.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isOccupied
                ? Colors.white.withValues(alpha: 0.08)
                : (isSelected ? color : Colors.white.withValues(alpha: 0.15)),
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isOccupied ? Colors.white38 : (isSelected ? Colors.black : Colors.white),
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              isOccupied ? "TAKEN" : price,
              style: TextStyle(
                color: isOccupied ? Colors.redAccent.withValues(alpha: 0.7) : (isSelected ? Colors.black87 : color),
                fontWeight: FontWeight.w800,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.0),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
      filled: true,
      fillColor: Colors.black.withValues(alpha: 0.3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}
