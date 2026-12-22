import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

class ZoomBox extends SingleChildRenderObjectWidget {
  const new({required this.scale, required super.child, super.key});

  final double scale;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderZoomBox(scale);

  @override
  void updateRenderObject(BuildContext context, RenderZoomBox renderObject) =>
      renderObject.scale = scale;
}

class RenderZoomBox extends RenderProxyBox {
  new(this._scale);

  double _scale;
  final _layer = LayerHandle<TransformLayer>();

  double get scale => _scale;

  set scale(double value) {
    if (value == _scale) return;
    _scale = value;
    markNeedsLayout();
  }

  Matrix4 get _matrix => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void performLayout() {
    child?.layout(BoxConstraints.tight(constraints.biggest / _scale));
    size = constraints.biggest;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) {
      _layer.layer = null;
      return;
    }
    _layer.layer = context.pushTransform(
      needsCompositing,
      offset,
      _matrix,
      (context, offset) => context.paintChild(child, offset),
      oldLayer: _layer.layer,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintTransform(
      transform: _matrix,
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_matrix);

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}
