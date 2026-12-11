import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import 'liquid_glass_nav_bar.dart';

// Native bars accept UIImage rather than Flutter widgets. Render only icons
// without an explicit SF Symbol in a detached tree, so Image/SVG/custom widgets
// keep their Flutter appearance without adding hidden content to the app UI.
class NativeNavigationIcons {
  NativeNavigationIcons(this.onChanged);

  final VoidCallback onChanged;
  final _renderers = <(int, bool), _NativeIconRenderer>{};
  final _images = <(int, bool), Uint8List>{};
  bool _disposed = false;
  bool _notificationPending = false;

  void update(
    BuildContext context,
    List<LiquidGlassNavItem> items, {
    required Color activeColor,
    required Color inactiveColor,
    bool dependenciesChanged = false,
  }) {
    final requiredKeys = <(int, bool)>{};
    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      if (item.iosSystemImage != null) continue;
      for (final selected in [false, true]) {
        if (selected && item.iosSelectedSystemImage != null) continue;
        final key = (index, selected);
        requiredKeys.add(key);
        final icon = selected ? item.activeIcon ?? item.icon : item.icon;
        final color = selected ? activeColor : inactiveColor;
        final previous = _renderers[key];
        if (!dependenciesChanged &&
            identical(previous?.icon, icon) &&
            previous?.color == color) {
          continue;
        }
        previous?.dispose();
        late final _NativeIconRenderer renderer;
        renderer = _NativeIconRenderer(context, icon, color, (bytes) {
          if (_disposed || _renderers[key] != renderer) return;
          _images[key] = bytes;
          _notify();
        });
        _renderers[key] = renderer;
      }
    }
    for (final key in _renderers.keys.toList()) {
      if (!requiredKeys.contains(key)) {
        _renderers.remove(key)!.dispose();
        _images.remove(key);
      }
    }
  }

  List<Map<String, Object?>> parameters(List<LiquidGlassNavItem> items) => [
        for (var index = 0; index < items.length; index++)
          {
            'label': items[index].label,
            'badge': items[index].badge,
            'iosSystemImage': items[index].iosSystemImage,
            'iosSelectedSystemImage': items[index].iosSelectedSystemImage,
            'iconPng': _images[(index, false)],
            'selectedIconPng': _images[(index, true)],
            'iconScale': _NativeIconRenderer.pixelRatio,
          },
      ];

  void _notify() {
    if (_notificationPending) return;
    _notificationPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notificationPending = false;
      if (!_disposed) onChanged();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void dispose() {
    _disposed = true;
    for (final renderer in _renderers.values) {
      renderer.dispose();
    }
    _renderers.clear();
    _images.clear();
  }
}

class _NativeIconRenderer {
  _NativeIconRenderer(
      BuildContext context, this.icon, this.color, this.onImage) {
    _pipeline = PipelineOwner(onNeedVisualUpdate: _schedule);
    _buildOwner =
        BuildOwner(onBuildScheduled: _schedule, focusManager: FocusManager());
    _pipeline.rootNode = _boundary;
    Widget child = DefaultAssetBundle(
      bundle: DefaultAssetBundle.of(context),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: Directionality(
          textDirection: Directionality.of(context),
          child: TickerMode(
            enabled: true,
            child: IconTheme(
              data: IconTheme.of(context).copyWith(color: color, size: 25),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: color),
                child:
                    SizedBox.square(dimension: 25, child: Center(child: icon)),
              ),
            ),
          ),
        ),
      ),
    );
    if (Localizations.maybeLocaleOf(context) != null) {
      child = Localizations.override(context: context, child: child);
    }
    _element = RenderObjectToWidgetAdapter<RenderBox>(
      container: _boundary,
      child: InheritedTheme.captureAll(context, child),
    ).attachToRenderTree(_buildOwner);
    _schedule();
  }

  static const pixelRatio = 3.0;
  final Widget icon;
  final Color color;
  final ValueChanged<Uint8List> onImage;
  final _boundary = RenderRepaintBoundary();
  late final PipelineOwner _pipeline;
  late final BuildOwner _buildOwner;
  late final RenderObjectToWidgetElement<RenderBox> _element;
  bool _scheduled = false;
  OffsetLayer? _rootLayer;
  bool _disposed = false;
  int _revision = 0;

  void _schedule() {
    if (_disposed || _scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _paint());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _paint() {
    if (_disposed) return;
    _scheduled = false;
    _buildOwner.buildScope(_element);
    _boundary.layout(const BoxConstraints.tightFor(width: 25, height: 25));
    if (_rootLayer == null) {
      _rootLayer = OffsetLayer()..attach(this);
      _boundary.scheduleInitialPaint(_rootLayer!);
    }
    _pipeline.flushLayout();
    _pipeline.flushCompositingBits();
    _pipeline.flushPaint();
    _buildOwner.finalizeTree();
    var waitingForImage = false;
    void inspect(RenderObject object) {
      if (object is RenderImage && object.image == null) waitingForImage = true;
      object.visitChildren(inspect);
    }

    inspect(_boundary);
    // Image providers may finish after the initial paint. Their repaint will
    // schedule another snapshot; never publish an empty loading frame.
    if (!waitingForImage) _encode(++_revision);
  }

  Future<void> _encode(int revision) async {
    final image = await _boundary.toImage(pixelRatio: pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (!_disposed && revision == _revision && data != null) {
        onImage(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      }
    } finally {
      image.dispose();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    RenderObjectToWidgetAdapter<RenderBox>(container: _boundary)
        .attachToRenderTree(_buildOwner, _element);
    _buildOwner.buildScope(_element);
    _buildOwner.finalizeTree();
    _buildOwner.focusManager.dispose();
    _pipeline.rootNode = null;
    _rootLayer?.detach();
    _boundary.dispose();
    _pipeline.dispose();
  }
}
