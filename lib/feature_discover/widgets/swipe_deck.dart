import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum SwipeDirection { left, right }

/// A Tinder-style stack: drag the top card past a third of the width (or
/// fling it) to swipe; let go earlier and it springs back. [cardBuilder]
/// gets how far the card is dragged, -1 (left) to 1 (right), for stamps.
class SwipeDeck<T> extends StatefulWidget {
  const SwipeDeck({
    super.key,
    required this.items,
    required this.cardBuilder,
    required this.onSwiped,
    this.backBuilder,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item, double drag) cardBuilder;

  /// The card peeking out behind the top one.
  final Widget Function(BuildContext context, T item)? backBuilder;
  final void Function(T item, SwipeDirection direction) onSwiped;

  @override
  State<SwipeDeck<T>> createState() => SwipeDeckState<T>();
}

class SwipeDeckState<T> extends State<SwipeDeck<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  Offset _drag = Offset.zero;
  Animation<Offset>? _animation;
  bool _pastThreshold = false;
  double _width = 1;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final animation = _animation;
      if (animation != null) setState(() => _drag = animation.value);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Swipes the top card as if dragged (the buttons under the deck).
  Future<void> swipe(SwipeDirection direction) async {
    if (widget.items.isEmpty || _controller.isAnimating) return;
    HapticFeedback.mediumImpact();
    await _flyOut(direction);
  }

  Future<void> _animateTo(Offset target, Duration duration, Curve curve) async {
    _animation = Tween(
      begin: _drag,
      end: target,
    ).animate(CurvedAnimation(parent: _controller, curve: curve));
    _controller.duration = duration;
    await _controller.forward(from: 0);
    _animation = null;
  }

  Future<void> _flyOut(SwipeDirection direction) async {
    final item = widget.items.first;
    final x = (direction == SwipeDirection.right ? 1 : -1) * _width * 1.6;
    await _animateTo(
      Offset(x, _drag.dy + 40),
      const Duration(milliseconds: 260),
      Curves.easeIn,
    );
    if (!mounted) return;
    setState(() {
      _drag = Offset.zero;
      _pastThreshold = false;
    });
    widget.onSwiped(item, direction);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_controller.isAnimating) return;
    setState(() => _drag += details.delta);
    final past = _drag.dx.abs() > _width * 0.33;
    if (past != _pastThreshold) {
      _pastThreshold = past;
      if (past) HapticFeedback.selectionClick();
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_controller.isAnimating) return;
    final vx = details.velocity.pixelsPerSecond.dx;
    if (_drag.dx.abs() > _width * 0.33 ||
        (vx.abs() > 900 && vx.sign == _drag.dx.sign)) {
      _flyOut(_drag.dx > 0 ? SwipeDirection.right : SwipeDirection.left);
    } else {
      _animateTo(
        Offset.zero,
        const Duration(milliseconds: 420),
        Curves.elasticOut,
      );
      _pastThreshold = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        _width = box.maxWidth;
        final items = widget.items;
        if (items.isEmpty) return const SizedBox.shrink();
        final progress = (_drag.dx / (_width * 0.33)).clamp(-1.0, 1.0);
        final lift = progress.abs();
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (items.length > 1)
              Positioned.fill(
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - lift)),
                  child: Transform.scale(
                    scale: 0.94 + 0.06 * lift,
                    alignment: Alignment.bottomCenter,
                    child:
                        widget.backBuilder?.call(context, items[1]) ??
                        widget.cardBuilder(context, items[1], 0),
                  ),
                ),
              ),
            Positioned.fill(
              child: GestureDetector(
                key: ValueKey(items.first),
                onPanUpdate: _onPanUpdate,
                onPanEnd: _onPanEnd,
                child: Transform.translate(
                  offset: _drag,
                  child: Transform.rotate(
                    angle: _drag.dx / _width * 0.32 * (math.pi / 4),
                    origin: Offset(0, box.maxHeight * 0.7),
                    child: widget.cardBuilder(context, items.first, progress),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
