import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Wraps a text so that a word is never split: when its longest word is wider
/// than the space, the whole text is drawn just small enough for that word to
/// fit. Works inside IntrinsicHeight rows (unlike a LayoutBuilder).
class WholeWords extends SingleChildRenderObjectWidget {
  const WholeWords({Key? key, required Widget child}) : super(key: key, child: child);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWholeWords();
}

class _RenderWholeWords extends RenderProxyBox {
  double _scale = 1;

  // A paragraph's smallest intrinsic width is the width of its longest word.
  double _scaleFor(double width) {
    final c = child;
    if (c == null || !width.isFinite || width <= 0) return 1;
    final longest = c.getMinIntrinsicWidth(double.infinity);
    return longest > width ? width / longest : 1;
  }

  BoxConstraints _childConstraints(BoxConstraints c, double s) => s == 1
      ? c
      : BoxConstraints(
          minWidth: c.minWidth / s,
          maxWidth: c.maxWidth / s,
          minHeight: c.minHeight / s,
          maxHeight: c.maxHeight / s);

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) => computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) {
    final c = child;
    if (c == null) return 0;
    final s = _scaleFor(width);
    return c.getMaxIntrinsicHeight(width / s) * s;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final c = child;
    if (c == null) return constraints.smallest;
    final s = _scaleFor(constraints.maxWidth);
    return constraints.constrain(c.getDryLayout(_childConstraints(constraints, s)) * s);
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    _scale = _scaleFor(constraints.maxWidth);
    // A hair narrower than exact, so rounding never pushes a letter down.
    if (_scale < 1) _scale = math.max(0.01, _scale * 0.99);
    c.layout(_childConstraints(constraints, _scale), parentUsesSize: true);
    size = constraints.constrain(c.size * _scale);
  }

  Matrix4 get _matrix => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    if (_scale == 1) {
      context.paintChild(c, offset);
    } else {
      context.pushTransform(needsCompositing, offset, _matrix, (ctx, o) => ctx.paintChild(c, o));
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) => transform.multiply(_matrix);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final c = child;
    if (c == null) return false;
    return result.addWithPaintTransform(
      transform: _matrix,
      position: position,
      hitTest: (r, p) => c.hitTest(r, position: p),
    );
  }
}
