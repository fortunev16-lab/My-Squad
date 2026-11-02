import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';

class GlowSlider extends StatefulWidget {
  final bool isActive;
  final bool isInitializing;
  final Function(bool) onToggle;

  const GlowSlider({
    super.key,
    required this.isActive,
    required this.onToggle,
    this.isInitializing = false,
  });

  @override
  State<GlowSlider> createState() => _GlowSliderState();
}

class _GlowSliderState extends State<GlowSlider> with SingleTickerProviderStateMixin {
  double _position = 0.0;
  late double _maxScroll;
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _maxScroll = constraints.maxWidth - 72; // Adjusted for 3D handle
        if (!_isDragging) {
          _position = widget.isActive ? _maxScroll : 0.0;
        }

        return Container(
          width: double.infinity,
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            color: Colors.black.withValues(alpha: 0.2),
            boxShadow: [
              // Inner Depth Shadow
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.05),
                offset: const Offset(0, 2),
                blurRadius: 2,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                offset: const Offset(0, -2),
                blurRadius: 2,
              ),
            ],
          ),
          child: Stack(
            children: [
              // Progress Glow with Depth
              AnimatedContainer(
                duration: _isDragging ? Duration.zero : const Duration(milliseconds: 300),
                width: _position + 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(36),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: widget.isActive 
                      ? [AppColors.statusError, AppColors.statusError.withValues(alpha: 0.7)]
                      : [AppColors.trustBlue, AppColors.trustBlue.withValues(alpha: 0.7)],
                  ),
                ),
              ),
              // Hint Text (Glassmorphism)
              Center(
                child: Text(
                  widget.isInitializing 
                      ? "STABILIZING LINK..." 
                      : (widget.isActive ? "SLIDE TO TERMINATE" : "SLIDE TO CONNECT"),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              // Draggable Handle with 3D Depth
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
                        HapticFeedback.vibrate(); // Heavy vibration for termination
                        widget.onToggle(false);
                      } else {
                        setState(() => _position = _maxScroll);
                      }
                    } else {
                      if (_position > _maxScroll * 0.6) {
                        HapticFeedback.mediumImpact(); // Crisp click for connection
                        widget.onToggle(true);
                      } else {
                        setState(() => _position = 0);
                      }
                    }
                  },
                  child: Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Colors.white, Color(0xFFE0E0E0)],
                        ),
                        boxShadow: [
                          // 3D Outer Shadow
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            offset: const Offset(4, 4),
                            blurRadius: 8,
                          ),
                          // Top Highlight
                          const BoxShadow(
                            color: Colors.white,
                            offset: Offset(-2, -2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          widget.isInitializing 
                            ? Icons.sync 
                            : (widget.isActive ? Icons.power_settings_new : Icons.chevron_right),
                          color: widget.isActive ? AppColors.statusError : AppColors.trustBlue,
                          size: 32,
                        ),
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

