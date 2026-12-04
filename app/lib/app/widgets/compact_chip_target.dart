import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// This fork (#24): a compact chip, whose density leaves it less than
/// 48 dp tall, with a tap target of at least 48 dp: the room around it is
/// laid out, and a tap there goes to the chip's nearest point. The chip
/// looks the same.
class CompactChipTarget extends SingleChildRenderObjectWidget {
  const new({required super.child, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCompactChipTarget();
}

class _RenderCompactChipTarget extends RenderShiftedBox {
  new() : super(null);

  static const double _min = kMinInteractiveDimension;

  Offset get _childOffset => (child!.parentData! as BoxParentData).offset;

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(const Size(_min, _min));
      return;
    }
    child.layout(constraints.loosen(), parentUsesSize: true);
    size = constraints.constrain(
      Size(
        child.size.width < _min ? _min : child.size.width,
        child.size.height < _min ? _min : child.size.height,
      ),
    );
    (child.parentData! as BoxParentData).offset = Alignment.center.alongOffset(
      size - child.size as Offset,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.constrain(const Size(_min, _min));
    final inner = child.getDryLayout(constraints.loosen());
    return constraints.constrain(
      Size(
        inner.width < _min ? _min : inner.width,
        inner.height < _min ? _min : inner.height,
      ),
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    final inner = super.computeMinIntrinsicHeight(width);
    return inner < _min ? _min : inner;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final inner = super.computeMaxIntrinsicHeight(width);
    return inner < _min ? _min : inner;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final child = this.child;
    if (child == null || !size.contains(position)) return false;
    // Beside the chip: a tap at its nearest point.
    final offset = _childOffset;
    final inside = (offset & child.size).deflate(1);
    final nearest = Offset(
      position.dx.clamp(inside.left, inside.right),
      position.dy.clamp(inside.top, inside.bottom),
    );
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(nearest - offset),
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }
}
