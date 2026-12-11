import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'fallback_glass.dart';
import 'liquid_glass_settings.dart';
import 'platform_glass.dart';

/// Builds a dropdown's trigger without imposing a surface, padding, or shape.
///
/// Connect [onPressed] to the trigger's tap handler. It is null when the
/// dropdown is disabled or has no enabled items. [isOpen] can drive an arrow
/// or other open-state decoration.
typedef LiquidGlassDropdownButtonBuilder = Widget Function(
  BuildContext context,
  VoidCallback? onPressed,
  bool isOpen,
);

/// One selectable entry in a [LiquidGlassDropdown].
class LiquidGlassDropdownItem<T> {
  const LiquidGlassDropdownItem({
    required this.value,
    required this.child,
    this.leading,
    this.trailing,
    this.enabled = true,
  });

  /// Value delivered to [LiquidGlassDropdown.onSelected].
  final T value;

  /// Arbitrary content for this entry, typically a [Text] widget.
  final Widget child;

  /// Optional content before the entry's label.
  final Widget? leading;

  /// Optional content after the label; replaces the selected checkmark.
  final Widget? trailing;

  /// Whether this entry can be selected by pointer or keyboard.
  final bool enabled;
}

/// A customizable trigger with a platform-adaptive glass dropdown menu.
///
/// Only the menu receives glass styling. [buttonBuilder] can return a normal
/// Flutter button, a `LiquidGlassButton`, or any custom interactive widget.
/// The menu uses native glass on iOS and macOS (native system material on
/// older OS versions), and the package's Flutter fallback elsewhere.
///
/// Selection is controlled: update [value] from [onSelected] if the menu should
/// mark the selected entry. Outside taps, Escape, and route back dismiss the
/// menu. Long menus scroll and placement respects screen edges and insets.
class LiquidGlassDropdown<T> extends StatefulWidget {
  const LiquidGlassDropdown({
    super.key,
    required this.items,
    required this.onSelected,
    required this.buttonBuilder,
    this.value,
    this.enabled = true,
    this.settings,
    this.androidColor,
    this.menuWidth = 240,
    this.menuMaxHeight = 320,
    this.menuPadding = const EdgeInsets.all(8),
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.alignment = AlignmentDirectional.bottomStart,
    this.offset = const Offset(0, 8),
    this.itemStyle,
    this.buttonFocusNode,
    this.onOpened,
    this.onClosed,
  }) : assert(menuWidth > 0 && menuWidth < double.infinity),
       assert(menuMaxHeight > 0 && menuMaxHeight < double.infinity);

  final List<LiquidGlassDropdownItem<T>> items;
  final ValueChanged<T> onSelected;
  final LiquidGlassDropdownButtonBuilder buttonBuilder;

  /// Selected value, compared with each item's value using equality.
  final T? value;

  /// Disables the trigger when false. An empty or entirely disabled menu also
  /// disables the trigger.
  final bool enabled;

  /// Menu glass settings; inherits the nearest settings scope when omitted.
  final LiquidGlassSettings? settings;

  /// Optional solid Android menu color, following the package's usual override.
  final Color? androidColor;

  /// Preferred width, reduced to fit the available screen width when needed.
  final double menuWidth;

  /// Maximum height before the menu contents scroll.
  final double menuMaxHeight;

  /// Padding between the menu's glass edge and its entries.
  final EdgeInsetsGeometry menuPadding;

  final BorderRadius borderRadius;

  /// Anchor point on the trigger; directional alignment supports RTL layouts.
  final AlignmentGeometry alignment;

  /// Offset from [alignment]. Horizontal offsets follow the text direction
  /// when [alignment] is directional.
  final Offset offset;

  /// Styling for the Flutter menu entries, including text, padding, shape,
  /// hover, focus, and disabled colors.
  final ButtonStyle? itemStyle;

  /// Optional focus node also assigned to the button in [buttonBuilder].
  /// Supplying the same node lets the menu restore focus to that button.
  /// The caller owns and disposes the node.
  final FocusNode? buttonFocusNode;

  final VoidCallback? onOpened;
  final VoidCallback? onClosed;

  @override
  State<LiquidGlassDropdown<T>> createState() => _LiquidGlassDropdownState<T>();
}

class _LiquidGlassDropdownState<T> extends State<LiquidGlassDropdown<T>> {
  final MenuController _controller = MenuController();
  LocalHistoryEntry? _historyEntry;
  bool _disposing = false;

  bool get _enabled =>
      widget.enabled && widget.items.any((item) => item.enabled);

  @override
  void didUpdateWidget(covariant LiquidGlassDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _controller.isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_enabled) _controller.close();
      });
    }
  }

  void _toggle() {
    if (!_enabled) return;
    if (_controller.isOpen) {
      _controller.close();
    } else {
      _controller.open();
    }
  }

  void _opened() {
    final route = ModalRoute.of(context);
    if (route != null) {
      _historyEntry = LocalHistoryEntry(
        onRemove: () {
          _historyEntry = null;
          if (mounted && !_disposing && _controller.isOpen) _controller.close();
        },
      );
      route.addLocalHistoryEntry(_historyEntry!);
    }
    setState(() {});
    widget.onOpened?.call();
  }

  void _closed() {
    final entry = _historyEntry;
    _historyEntry = null;
    entry?.remove();
    if (mounted && !_disposing) {
      setState(() {});
      widget.onClosed?.call();
    }
  }

  @override
  void dispose() {
    // Do not notify or try to close the MenuAnchor while it is unmounting.
    _disposing = true;
    final entry = _historyEntry;
    _historyEntry = null;
    entry?.remove();
    super.dispose();
  }

  Widget _buildMenu(BuildContext context) {
    final media = MediaQuery.of(context);
    // MenuAnchor reserves eight logical pixels on each edge. Keep the glass
    // within that same space so only the contents scroll, never the surface.
    final availableWidth = math.max(
      0.0,
      media.size.width -
          media.padding.horizontal -
          media.viewInsets.horizontal -
          16,
    );
    final availableHeight = math.max(
      0.0,
      media.size.height -
          media.padding.vertical -
          media.viewInsets.vertical -
          16,
    );
    var settings = LiquidGlassSettings.resolve(context, widget.settings);
    if (widget.androidColor != null) {
      settings = settings.copyWith(androidColor: widget.androidColor);
    }
    final firstEnabled = widget.items.indexWhere((item) => item.enabled);
    final selected = widget.items.indexWhere(
      (item) => item.enabled && item.value == widget.value,
    );

    return SizedBox(
      width: math.min(widget.menuWidth, availableWidth),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: math.min(widget.menuMaxHeight, availableHeight),
        ),
        // A separate native host keeps the floating menu above page-level
        // hosts. Independent fallback filters avoid overlapping shared blur.
        child: LiquidGlassBackdropGroup(
          // The menu's surface fills its layout bounds. Give the clipped
          // native platform view room to paint the outer rim and shadow.
          nativeEffectPadding: const EdgeInsets.all(32),
          disableBlurWhileScrolling: false,
          disableShadowsWhileScrolling: false,
          child: PlatformGlass(
            settings: settings,
            useSharedBackdrop: false,
            borderRadius: widget.borderRadius,
            child: ClipRRect(
              borderRadius: widget.borderRadius,
              child: Material(
                type: MaterialType.transparency,
                child: SingleChildScrollView(
                  primary: false,
                  padding: widget.menuPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, item) in widget.items.indexed)
                        Semantics(
                          selected: item.value == widget.value,
                          child: MenuItemButton(
                            autofocus:
                                index ==
                                (selected < 0 ? firstEnabled : selected),
                            style: widget.itemStyle,
                            leadingIcon: item.leading,
                            trailingIcon:
                                item.trailing ??
                                (item.value == widget.value
                                    ? const Icon(Icons.check, size: 18)
                                    : null),
                            onPressed: item.enabled && _enabled
                                ? () {
                                    if (mounted && _enabled) {
                                      widget.onSelected(item.value);
                                    }
                                  }
                                : null,
                            child: item.child,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      controller: _controller,
      childFocusNode: widget.buttonFocusNode,
      onOpen: _opened,
      onClose: _closed,
      consumeOutsideTap: true,
      crossAxisUnconstrained: false,
      clipBehavior: Clip.none,
      alignmentOffset: widget.offset,
      style: MenuStyle(
        alignment: widget.alignment,
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        side: const WidgetStatePropertyAll(BorderSide.none),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: widget.borderRadius),
        ),
        visualDensity: VisualDensity.standard,
      ),
      menuChildren: [_buildMenu(context)],
      builder: (context, controller, child) => widget.buttonBuilder(
        context,
        _enabled ? _toggle : null,
        controller.isOpen,
      ),
    );
  }
}
