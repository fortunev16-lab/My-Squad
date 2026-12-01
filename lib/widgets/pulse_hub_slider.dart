import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PulseHubSlider extends StatefulWidget {
  final bool isActive;
  final bool isInitializing;
  final Function(bool) onToggle;

  const PulseHubSlider({
    super.key,
    required this.isActive,
    required this.onToggle,
    this.isInitializing = false,
  });

  @override
  State<PulseHubSlider> createState() => _PulseHubSliderState();
}

class _PulseHubSliderState extends State<PulseHubSlider> {
  double _position = 0.0;
  late double _maxScroll;
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _maxScroll = constraints.maxWidth - 64;
        if (!_isDragging) {
          _position = widget.isActive ? _maxScroll : 0.0;
        }

        return Container(
          width: double.infinity,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            color: Colors.white.withValues(alpha: 0.05),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Stack(
            children: [
              AnimatedContainer(
                duration: _isDragging ? Duration.zero : const Duration(milliseconds: 300),
                width: _position + 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: LinearGradient(
                    colors: widget.isActive 
                      ? [Colors.redAccent, Colors.redAccent.withValues(alpha: 0.5)]
                      : [Colors.cyanAccent, Colors.cyanAccent.withValues(alpha: 0.5)],
                  ),
                ),
              ),
              Center(
                child: Text(
                  widget.isInitializing 
                      ? "UNITING ON THE WAVE..." 
                      : (widget.isActive ? "SLIDE TO LEAVE COMMUNITY" : "SLIDE TO JOIN COMMUNITY"),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Positioned(
                left: _position,
                child: GestureDetector(
                  onHorizontalDragStart: (_) => setState(() => _isDragging = true),
                  onHorizontalDragUpdate: (details) {
                    if (widget.isInitializing) return;
                    setState(() {
                      _position += details.delta.dx;
                      if (_position < 0) _position = 0;
                      if (_position > _maxScroll) _position = _maxScroll;
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    setState(() => _isDragging = false);
                    if (widget.isInitializing) return;
                    
                    if (widget.isActive) {
                      if (_position < _maxScroll * 0.4) {
                        HapticFeedback.vibrate();
                        widget.onToggle(false);
                      } else {
                        setState(() => _position = _maxScroll);
                      }
                    } else {
                      if (_position > _maxScroll * 0.6) {
                        HapticFeedback.mediumImpact();
                        widget.onToggle(true);
                      } else {
                        setState(() => _position = 0);
                      }
                    }
                  },
                  child: Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                        ],
                      ),
                      child: Icon(
                        widget.isInitializing 
                          ? Icons.sync 
                          : (widget.isActive ? Icons.power_settings_new : Icons.chevron_right),
                        color: widget.isActive ? Colors.redAccent : Colors.cyanAccent,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
