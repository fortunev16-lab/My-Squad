import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class CreatorPitchMarquee extends StatefulWidget {
  const CreatorPitchMarquee({super.key});

  @override
  State<CreatorPitchMarquee> createState() => _CreatorPitchMarqueeState();
}

class _CreatorPitchMarqueeState extends State<CreatorPitchMarquee> {
  late ScrollController _scrollController;
  Timer? _timer;
  StreamSubscription<DatabaseEvent>? _marqueeSubscription;

  static const List<String> _fallbackPitches = [
    "Drop a banger? 🎸 Promote your song here!",
    "Want more followers? 📸 Link your Insta/TikTok!",
    "Built a cool app? 🚀 Show it to the squad!",
    "Growing the wave = Growing YOUR audience. 🌊",
    "Partner with the Engine. Get seen by thousands. 🦾",
  ];

  List<String> _pitches = List.from(_fallbackPitches);

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    
    _listenToMarqueeAnnouncements();

    // Start auto-scroll after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startScrolling();
    });
  }

  void _listenToMarqueeAnnouncements() {
    final db = FirebaseDatabase.instance.ref();
    
    // Primary node: config/marquee_announcements
    _marqueeSubscription = db.child('config/marquee_announcements').onValue.listen((event) {
      if (!_processMarqueeSnapshot(event.snapshot)) {
        // Backup node: marquee
        db.child('marquee').get().then((snapshot) {
          if (!_processMarqueeSnapshot(snapshot)) {
            if (mounted) setState(() => _pitches = List.from(_fallbackPitches));
          }
        }).catchError((_) {
          if (mounted) setState(() => _pitches = List.from(_fallbackPitches));
        });
      }
    }, onError: (_) {
      if (mounted) setState(() => _pitches = List.from(_fallbackPitches));
    });
  }

  bool _processMarqueeSnapshot(DataSnapshot snapshot) {
    if (!snapshot.exists || snapshot.value == null) return false;

    final List<String> fetched = [];
    final rawVal = snapshot.value;

    if (rawVal is List) {
      for (var item in rawVal) {
        if (item != null) {
          if (item is Map) {
            fetched.add(item['text'] as String? ?? item['title'] as String? ?? item.toString());
          } else {
            fetched.add(item.toString());
          }
        }
      }
    } else if (rawVal is Map) {
      for (var val in rawVal.values) {
        if (val != null) {
          if (val is Map) {
            fetched.add(val['text'] as String? ?? val['title'] as String? ?? val.toString());
          } else {
            fetched.add(val.toString());
          }
        }
      }
    } else if (rawVal is String && rawVal.trim().isNotEmpty) {
      fetched.add(rawVal.trim());
    }

    if (fetched.isNotEmpty && mounted) {
      setState(() {
        _pitches = fetched;
      });
      return true;
    }
    return false;
  }

  void _startScrolling() {
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (_scrollController.hasClients) {
        double maxScroll = _scrollController.position.maxScrollExtent;
        double currentScroll = _scrollController.offset;
        
        // Loop back to start if reached the end
        if (currentScroll >= maxScroll) {
          _scrollController.jumpTo(0);
        } else {
          _scrollController.jumpTo(currentScroll + 1);
        }
      }
    });
  }

  @override
  void dispose() {
    _marqueeSubscription?.cancel();
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_pitches.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 24,
      width: double.infinity,
      child: IgnorePointer( // Prevent user from manually scrolling
        child: ListView.builder(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          itemBuilder: (context, index) {
            // Use modulo to create infinite scrolling effect
            final pitch = _pitches[index % _pitches.length];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Center(
                child: Text(
                  pitch,
                  style: const TextStyle(
                    color: Color(0xFF5CE1C6),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
