import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../services/pulse_analytics_service.dart';

class ChampionSpotlightDialog extends StatefulWidget {
  const ChampionSpotlightDialog({super.key});

  @override
  State<ChampionSpotlightDialog> createState() => _ChampionSpotlightDialogState();
}

class _ChampionSpotlightDialogState extends State<ChampionSpotlightDialog> {
  final TextEditingController _shoutoutController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  bool _isUploading = false;
  String? _errorMessage;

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

  Future<String?> _uploadToCloudinary(XFile file) async {
    try {
      final Uri uri = Uri.parse('https://api.cloudinary.com/v1_1/dmqceqtbw/image/upload');
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = 'ml_default' // Standard unsigned preset
        ..files.add(await http.MultipartFile.fromPath('file', file.path));

      final response = await request.send();
      if (response.statusCode == 200) {
        final respStr = await response.stream.bytesToString();
        final Map<String, dynamic> data = json.decode(respStr);
        return data['secure_url'] as String?;
      } else {
        // Retry with unsigned fallback preset
        final retryRequest = http.MultipartRequest('POST', uri)
          ..fields['upload_preset'] = 'squad_wallpapers'
          ..files.add(await http.MultipartFile.fromPath('file', file.path));
        final retryResp = await retryRequest.send();
        if (retryResp.statusCode == 200) {
          final respStr = await retryResp.stream.bytesToString();
          final Map<String, dynamic> data = json.decode(respStr);
          return data['secure_url'] as String?;
        }
      }
    } catch (e) {
      debugPrint("SYSLOG: Cloudinary Upload Exception: $e");
    }
    return null;
  }

  void _submitSpotlight() async {
    if (_selectedImage == null) {
      setState(() => _errorMessage = "Please select a wallpaper image!");
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    final String? uploadedUrl = await _uploadToCloudinary(_selectedImage!);

    if (uploadedUrl != null) {
      final String shoutout = _shoutoutController.text.trim();
      final String link = _linkController.text.trim();

      await PulseAnalyticsService().submitDailySpotlight(
        imageUrl: uploadedUrl,
        shoutout: shoutout.isNotEmpty ? shoutout : "Daily Champion Spotlight",
        externalLink: link,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("🚀 Spotlight Published! Your wallpaper is live globally!")),
        );
        Navigator.pop(context);
      }
    } else {
      setState(() {
        _isUploading = false;
        _errorMessage = "Image upload failed. Check network and try again!";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.4), width: 1.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 44),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "CLAIM DAILY SPOTLIGHT 👑",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "You placed #1 on the Squad Leaderboard! Set tomorrow's global wallpaper and feature your song or project to thousands of members.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 20),

                  // Image Picker Preview
                  GestureDetector(
                    onTap: _isUploading ? null : _pickImage,
                    child: Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4), width: 1.5),
                        image: _selectedImage != null
                            ? DecorationImage(
                                image: FileImage(File(_selectedImage!.path)),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _selectedImage == null
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate_rounded, color: Colors.cyanAccent, size: 40),
                                SizedBox(height: 8),
                                Text(
                                  "TAP TO CHOOSE WALLPAPER",
                                  style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 12),
                                ),
                              ],
                            )
                          : Container(
                              alignment: Alignment.topRight,
                              padding: const EdgeInsets.all(8),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.black80, shape: BoxShape.circle),
                                child: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Shoutout / Message Input
                  TextField(
                    controller: _shoutoutController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: "What are you building or listening to? (e.g. My new song on Spotify)",
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      filled: true,
                      fillColor: Colors.black26,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // External Link Input
                  TextField(
                    controller: _linkController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      hintText: "Project/Song Link (e.g. https://spotify.com/...)",
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      filled: true,
                      fillColor: Colors.black26,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],

                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isUploading ? null : _submitSpotlight,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 54),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _isUploading
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2)),
                              SizedBox(width: 12),
                              Text("UPLOADING WALLPAPER...", style: TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          )
                        : const Text("PUBLISH TO THE SQUAD 🚀", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Cancel", style: TextStyle(color: Colors.white38)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
