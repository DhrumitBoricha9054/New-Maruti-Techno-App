import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Enum of bundled `useAnimations` Lottie micro-animations in `assets/animations/`.
enum UseAnimType {
  alertCircle('alertCircle'),
  alertTriangle('alertTriangle'),
  arrowDown('arrowDown'),
  box('box'),
  checkCircle('checkCircle'),
  checkmark('checkmark'),
  clock('clock'),
  codesandbox('codesandbox'),
  help('help'),
  home('home'),
  loading2('loading2'),
  lock('lock'),
  notification('notification'),
  plusToX('plusToX'),
  refreshCcw('refreshCcw'),
  searchToX('searchToX'),
  truck('truck'),
  visibility('visibility'),
  wifiOff('wifiOff');

  const UseAnimType(this.fileName);
  final String fileName;
}

/// Flutter equivalent of `UseAnimations` rendering bundled Lottie micro-animations.
class UseAnimationIcon extends StatefulWidget {
  const UseAnimationIcon({
    super.key,
    required this.type,
    this.size = 24,
    this.color,
    this.repeat = false,
    this.animate = true,
    this.progress,
    this.triggerKey,
  });

  final UseAnimType type;
  final double size;
  final Color? color;
  final bool repeat;
  final bool animate;
  final double? progress;
  final Object? triggerKey;

  @override
  State<UseAnimationIcon> createState() => _UseAnimationIconState();
}

class _UseAnimationIconState extends State<UseAnimationIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didUpdateWidget(covariant UseAnimationIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.type != oldWidget.type) {
      _loaded = false;
      return;
    }
    if (!_loaded) return;

    if (widget.progress != null) {
      _controller.animateTo(
        widget.progress!.clamp(0.0, 1.0),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    if (widget.triggerKey != oldWidget.triggerKey ||
        (widget.animate && !oldWidget.animate) ||
        (!widget.animate && oldWidget.animate) ||
        widget.repeat != oldWidget.repeat) {
      _syncPlayback();
    }
  }

  void _syncPlayback() {
    if (!widget.animate) {
      _controller.stop();
      _controller.value = 0;
      return;
    }
    if (widget.repeat) {
      _controller.repeat();
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget child = SizedBox(
      width: widget.size,
      height: widget.size,
      child: Lottie.asset(
        'assets/animations/${widget.type.fileName}.json',
        controller: _controller,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        onLoaded: (composition) {
          _controller.duration = composition.duration;
          _loaded = true;
          if (widget.progress != null) {
            _controller.value = widget.progress!.clamp(0.0, 1.0);
          } else {
            _syncPlayback();
          }
        },
        errorBuilder: (_, _, _) => Icon(
          Icons.widgets_rounded,
          size: widget.size * 0.85,
          color: widget.color,
        ),
      ),
    );

    if (widget.color != null) {
      child = ColorFiltered(
        colorFilter: ColorFilter.mode(widget.color!, BlendMode.srcIn),
        child: child,
      );
    }

    return child;
  }
}
