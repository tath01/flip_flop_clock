import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/app_settings.dart';

class FlipCard extends StatefulWidget {
  const FlipCard({
    super.key,
    required this.value,
    required this.width,
    required this.height,
    required this.settings,
    this.label,
    this.badge,
    this.accentOverride,
  });

  final String value;
  final double width;
  final double height;
  final AppSettings settings;
  final String? label;
  final String? badge;
  final Color? accentOverride;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late String _currentValue;
  late String _previousValue;
  bool _isFlipping = false;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.value;
    _previousValue = widget.value;
    _controller = AnimationController(
      vsync: this,
      duration: widget.settings.flipSpeed.duration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _previousValue = _currentValue;
            _isFlipping = false;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.duration != widget.settings.flipSpeed.duration) {
      _controller.duration = widget.settings.flipSpeed.duration;
    }
    if (widget.value != _currentValue) {
      _previousValue = _currentValue;
      _currentValue = widget.value;
      _isFlipping = true;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final w = widget.width.clamp(24.0, 900.0);
    final h = widget.height.clamp(28.0, 900.0);
    final radius = math.min(s.borderRadius, math.min(w, h) * 0.24);
    final cardColor = s.cardColor;
    final isLightCard = cardColor.computeLuminance() > 0.55;
    final topColor = isLightCard
        ? Color.lerp(cardColor, Colors.white, 0.22)!
        : Color.lerp(cardColor, Colors.white, 0.055)!;
    final bottomColor = isLightCard
        ? Color.lerp(cardColor, Colors.black, 0.04)!
        : Color.lerp(cardColor, Colors.black, 0.14)!;
    final splitGap = s.hingeStyle == FlipHingeStyle.seamless
        ? 0.0
        : (s.hingeStyle == FlipHingeStyle.hairline
            ? 1.0
            : s.splitGap.clamp(0.5, h * 0.06));
    final halfHeight = h / 2;
    final fontSize = (h * 0.64 * s.digitScale).clamp(12.0, 460.0);
    final digitStyle = s.buildDigitTextStyle(fontSize);

    final shadowAlpha = (isLightCard ? 0.18 : 0.55) * s.elevation;
    final borderColor = s.borderWidth > 0 ? s.borderColor : Colors.transparent;
    final accent = widget.accentOverride ?? s.accentColor;

    Widget buildDigitFace(String text, {required bool isTop}) {
      return SizedBox(
        width: w,
        height: h,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: w * 0.06),
              child: Text(
                text,
                maxLines: 1,
                softWrap: false,
                style: digitStyle,
              ),
            ),
          ),
        ),
      );
    }

    Widget buildHalfCard({
      required String text,
      required bool isTop,
      double shadowOpacity = 0.0,
    }) {
      final clipRadius = isTop
          ? BorderRadius.vertical(top: Radius.circular(radius))
          : BorderRadius.vertical(bottom: Radius.circular(radius));

      return ClipRRect(
        borderRadius: clipRadius,
        child: SizedBox(
          width: w,
          height: halfHeight,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // Surface fill
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isTop
                        ? [
                            topColor,
                            Color.lerp(topColor, Colors.black,
                                isLightCard ? 0.025 : 0.08)!,
                          ]
                        : [
                            Color.lerp(bottomColor, Colors.white,
                                isLightCard ? 0.02 : 0.03)!,
                            bottomColor,
                          ],
                  ),
                ),
              ),
              // Subtle gloss sheen on top flap
              if (isTop && s.showGlossSheen)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: isLightCard ? 0.35 : 0.06),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              // Positioned full-height digit so top/bottom align perfectly
              Positioned(
                top: isTop ? 0 : -halfHeight,
                left: 0,
                right: 0,
                height: h,
                child: buildDigitFace(text, isTop: isTop),
              ),
              // Optional AM/PM badge on top-left corner
              if (isTop && widget.badge != null && widget.badge!.isNotEmpty)
                Positioned(
                  top: math.max(5.0, h * 0.06),
                  left: math.max(7.0, w * 0.07),
                  child: Text(
                    widget.badge!,
                    style: TextStyle(
                      color: accent.withValues(alpha: 0.9),
                      fontSize: (h * 0.095).clamp(9.0, 22.0),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              // Inner edge vignette near hinge
              if (s.hingeStyle != FlipHingeStyle.seamless)
                Positioned(
                  top: isTop ? null : 0,
                  bottom: isTop ? 0 : null,
                  left: 0,
                  right: 0,
                  height: math.max(1.5, h * 0.035),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: isTop
                            ? Alignment.bottomCenter
                            : Alignment.topCenter,
                        end: isTop
                            ? Alignment.topCenter
                            : Alignment.bottomCenter,
                        colors: [
                          Colors.black
                              .withValues(alpha: isLightCard ? 0.08 : 0.28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              // Outer subtle border on half card
              if (s.borderWidth > 0)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: clipRadius,
                        border: Border.all(
                          color: borderColor,
                          width: s.borderWidth,
                        ),
                      ),
                    ),
                  ),
                ),
              // Dynamic folding shadow overlay
              if (shadowOpacity > 0.001)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black.withValues(
                      alpha: shadowOpacity.clamp(0.0, 0.72),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Soft ambient drop shadow beneath whole flip box
          if (s.elevation > 0.02)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: shadowAlpha),
                      blurRadius: 24 * s.elevation + 4,
                      offset: Offset(0, 10 * s.elevation + 2),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: shadowAlpha * 0.45),
                      blurRadius: 6 * s.elevation + 2,
                      offset: Offset(0, 3 * s.elevation + 1),
                    ),
                  ],
                ),
              ),
            ),

          // Physical stacked flap backing peeking below card
          if (s.showCardBacking) ...[
            Positioned(
              left: w * 0.035,
              right: w * 0.035,
              bottom: -math.max(3.0, h * 0.022),
              height: h * 0.14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color.lerp(bottomColor, Colors.black, 0.25),
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(radius * 0.9)),
                  border: s.borderWidth > 0
                      ? Border.all(
                          color: borderColor.withValues(alpha: 0.6),
                          width: math.min(s.borderWidth, 1.0),
                        )
                      : null,
                ),
              ),
            ),
            Positioned(
              left: w * 0.018,
              right: w * 0.018,
              bottom: -math.max(1.5, h * 0.011),
              height: h * 0.14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color.lerp(bottomColor, Colors.black, 0.12),
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(radius * 0.95)),
                ),
              ),
            ),
          ],

          // Core 3D split-flap animation stack
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final raw = _isFlipping ? _controller.value : 1.0;
              final firstHalf = raw < 0.5;
              final topFold = Curves.easeInQuad.transform(
                (raw / 0.5).clamp(0.0, 1.0),
              );
              final bottomUnfold = Curves.easeOutCubic.transform(
                ((raw - 0.5) / 0.5).clamp(0.0, 1.0),
              );

              final perspective = Matrix4.identity()..setEntry(3, 2, 0.0014);

              return Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Static top half (shows next/current value)
                      buildHalfCard(
                        text: _currentValue,
                        isTop: true,
                        shadowOpacity: _isFlipping && firstHalf
                            ? 0.28 * (1.0 - topFold)
                            : 0.0,
                      ),
                      // Static bottom half (shows old value until flip completes past 90°)
                      buildHalfCard(
                        text: _isFlipping ? _previousValue : _currentValue,
                        isTop: false,
                        shadowOpacity: _isFlipping && !firstHalf
                            ? 0.34 * bottomUnfold
                            : 0.0,
                      ),
                    ],
                  ),

                  // Animated top flap folding down (0 -> -90 deg)
                  if (_isFlipping && firstHalf)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: perspective.clone()
                          ..rotateX(topFold * (math.pi / 2)),
                        child: buildHalfCard(
                          text: _previousValue,
                          isTop: true,
                          shadowOpacity: 0.52 * topFold,
                        ),
                      ),
                    ),

                  // Animated bottom flap unfolding down (-90 -> 0 deg)
                  if (_isFlipping && !firstHalf)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Transform(
                        alignment: Alignment.topCenter,
                        transform: perspective.clone()
                          ..rotateX(-(1.0 - bottomUnfold) * (math.pi / 2)),
                        child: buildHalfCard(
                          text: _currentValue,
                          isTop: false,
                          shadowOpacity: 0.42 * (1.0 - bottomUnfold),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          // Center split line / hinge gap
          if (splitGap > 0.01)
            Positioned(
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: splitGap,
                  color: s.hingeStyle == FlipHingeStyle.hairline
                      ? (isLightCard
                          ? Colors.black.withValues(alpha: 0.22)
                          : Colors.black.withValues(alpha: 0.72))
                      : (isLightCard
                          ? const Color(0xFF2B2B2B).withValues(alpha: 0.30)
                          : Colors.black.withValues(alpha: 0.90)),
                ),
              ),
            ),

          // Optional mechanical rivets style
          if (s.hingeStyle == FlipHingeStyle.rivets) ...[
            Positioned(
              left: math.max(5.0, w * 0.042),
              child: _HingeRivet(
                size: (h * 0.045).clamp(4.0, 10.0),
                isLightCard: isLightCard,
                accent: accent,
              ),
            ),
            Positioned(
              right: math.max(5.0, w * 0.042),
              child: _HingeRivet(
                size: (h * 0.045).clamp(4.0, 10.0),
                isLightCard: isLightCard,
                accent: accent,
              ),
            ),
          ],

          // Optional side hinge tabs
          if (s.showHingeTabs && s.hingeStyle != FlipHingeStyle.seamless) ...[
            Positioned(
              left: -math.max(2.0, w * 0.014),
              child: _SideHingeTab(
                width: math.max(4.0, w * 0.032),
                height: math.max(10.0, h * 0.14),
                color: Color.lerp(cardColor, Colors.black, isLightCard ? 0.18 : 0.45)!,
                borderColor: borderColor,
              ),
            ),
            Positioned(
              right: -math.max(2.0, w * 0.014),
              child: _SideHingeTab(
                width: math.max(4.0, w * 0.032),
                height: math.max(10.0, h * 0.14),
                color: Color.lerp(cardColor, Colors.black, isLightCard ? 0.18 : 0.45)!,
                borderColor: borderColor,
              ),
            ),
          ],

          // Unit label centered underneath the card
          if (widget.label != null && s.showLabels)
            Positioned(
              bottom: -math.max(22.0, h * 0.16),
              child: Text(
                widget.label!,
                style: TextStyle(
                  color: s.labelColor,
                  fontSize: (h * 0.088).clamp(9.5, 16.0),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HingeRivet extends StatelessWidget {
  const _HingeRivet({
    required this.size,
    required this.isLightCard,
    required this.accent,
  });

  final double size;
  final bool isLightCard;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isLightCard
            ? Colors.black.withValues(alpha: 0.45)
            : Color.lerp(Colors.grey.shade700, accent, 0.3),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.55),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.12),
            blurRadius: 1,
            offset: const Offset(0, 0.5),
          ),
        ],
      ),
    );
  }
}

class _SideHingeTab extends StatelessWidget {
  const _SideHingeTab({
    required this.width,
    required this.height,
    required this.color,
    required this.borderColor,
  });

  final double width;
  final double height;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(width * 0.5),
        border: Border.all(
          color: borderColor.withValues(alpha: 0.7),
          width: 0.7,
        ),
      ),
    );
  }
}
