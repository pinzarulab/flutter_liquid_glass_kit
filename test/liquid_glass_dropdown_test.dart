import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_liquid_glass_kit/flutter_liquid_glass_kit.dart';
import 'package:flutter_liquid_glass_kit/src/fallback_glass.dart';
import 'package:flutter_liquid_glass_kit/src/native_glass_group.dart';
import 'package:flutter_test/flutter_test.dart';

const _items = [
  LiquidGlassDropdownItem(value: 'first', child: Text('First option')),
  LiquidGlassDropdownItem(
    value: 'disabled',
    enabled: false,
    child: Text('Disabled option'),
  ),
  LiquidGlassDropdownItem(value: 'last', child: Text('Last option')),
];

Widget _button(BuildContext context, VoidCallback? onPressed, bool isOpen) {
  return ElevatedButton(
    onPressed: onPressed,
    child: Text(isOpen ? 'Close menu' : 'Open menu'),
  );
}

Widget _app({
  ValueChanged<String>? onSelected,
  List<LiquidGlassDropdownItem<String>> items = _items,
  bool enabled = true,
  LiquidGlassSettings? settings,
  ButtonStyle? itemStyle,
  AlignmentGeometry position = Alignment.center,
  TextDirection direction = TextDirection.ltr,
  double menuMaxHeight = 320,
  FocusNode? focusNode,
  VoidCallback? onOpened,
  VoidCallback? onClosed,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Directionality(
        textDirection: direction,
        child: LiquidGlassBackdropGroup(
          settings: settings,
          shareBackdropFilters: true,
          child: Align(
            alignment: position,
            child: LiquidGlassDropdown<String>(
              items: items,
              enabled: enabled,
              itemStyle: itemStyle,
              value: 'first',
              menuMaxHeight: menuMaxHeight,
              buttonFocusNode: focusNode,
              onOpened: onOpened,
              onClosed: onClosed,
              onSelected: onSelected ?? (_) {},
              buttonBuilder: focusNode == null
                  ? _button
                  : (context, onPressed, isOpen) => ElevatedButton(
                      focusNode: focusNode,
                      onPressed: onPressed,
                      child: const Text('Open menu'),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('Open menu'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('accepts and renders a material_ui ButtonStyle', (tester) async {
    await tester.pumpWidget(
      _app(
        itemStyle: TextButton.styleFrom(
          foregroundColor: Colors.orange,
          textStyle: const TextStyle(fontSize: 21),
        ),
      ),
    );
    await _open(tester);

    final text = tester.widget<RichText>(
      find
          .descendant(
            of: find.byType(MenuItemButton).first,
            matching: find.byType(RichText),
          )
          .first,
    );
    expect(text.text.style?.color, Colors.orange);
    expect(text.text.style?.fontSize, 21);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the custom trigger plain and reports typed selection', (
    tester,
  ) async {
    String? selected;
    var opens = 0;
    var closes = 0;
    await tester.pumpWidget(
      _app(
        onSelected: (value) => selected = value,
        onOpened: () => opens++,
        onClosed: () => closes++,
      ),
    );

    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(find.byType(PlatformGlass), findsNothing);
    await _open(tester);
    expect(find.text('Close menu'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byType(FallbackGlass), findsOneWidget);

    await tester.tap(find.text('Disabled option'));
    await tester.pumpAndSettle();
    expect(selected, isNull);
    expect(find.text('First option'), findsOneWidget);

    await tester.tap(find.text('Last option'));
    await tester.pumpAndSettle();
    expect(selected, 'last');
    expect(find.text('First option'), findsNothing);
    expect(find.text('Open menu'), findsOneWidget);
    expect(opens, 1);
    expect(closes, 1);
  });

  testWidgets('outside taps, trigger, Escape, and route back dismiss', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await _open(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('First option'), findsNothing);

    await _open(tester);
    await tester.tap(find.text('Close menu'));
    await tester.pumpAndSettle();
    expect(find.text('First option'), findsNothing);

    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('First option'), findsNothing);

    await _open(tester);
    final context = tester.element(find.byType(ElevatedButton));
    expect(await Navigator.of(context).maybePop(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('First option'), findsNothing);
    expect(find.text('Open menu'), findsOneWidget);
  });

  testWidgets('keyboard skips disabled entries and restores trigger focus', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    String? selected;
    await tester.pumpWidget(
      _app(focusNode: focusNode, onSelected: (value) => selected = value),
    );
    focusNode.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, 'last');
    expect(find.text('First option'), findsNothing);
    expect(focusNode.hasFocus, isTrue);
  });

  testWidgets(
    'disabled, empty, and entirely disabled menus disable the trigger',
    (tester) async {
      for (final app in [
        _app(enabled: false),
        _app(items: []),
        _app(items: [_items[1]]),
      ]) {
        await tester.pumpWidget(app);
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull,
        );
        await tester.tap(find.text('Open menu'));
        await tester.pumpAndSettle();
        expect(find.byType(PlatformGlass), findsNothing);
      }
    },
  );

  testWidgets('disabling or unmounting an open dropdown cleans up its menu', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await _open(tester);
    await tester.pumpWidget(_app(enabled: false));
    await tester.pumpAndSettle();
    expect(find.text('First option'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_app());
    await _open(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'inherits settings and keeps overlapping fallback blur independent',
    (tester) async {
      const settings = LiquidGlassSettings(
        tintColor: Colors.purple,
        blurSigma: 6,
      );
      await tester.pumpWidget(_app(settings: settings));
      await _open(tester);
      final glass = tester.widget<FallbackGlass>(find.byType(FallbackGlass));
      expect(glass.settings, settings);
      expect(glass.useSharedBackdrop, isFalse);
      expect(
        tester
            .widget<BackdropFilter>(find.byType(BackdropFilter))
            .backdropGroupKey,
        isNull,
      );
    },
  );

  testWidgets('long menus scroll to entries within a fixed glass surface', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      _app(
        menuMaxHeight: 160,
        items: List.generate(
          30,
          (index) => LiquidGlassDropdownItem(
            value: '$index',
            child: Text('Option $index'),
          ),
        ),
        onSelected: (value) => selected = value,
      ),
    );
    await _open(tester);
    final before = tester.getRect(find.byType(PlatformGlass));
    expect(before.height, lessThanOrEqualTo(160));
    await tester.ensureVisible(find.text('Option 29'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(PlatformGlass)), before);
    await tester.tap(find.text('Option 29'));
    await tester.pumpAndSettle();
    expect(selected, '29');
  });

  testWidgets('fits small screens and flips above a low trigger', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(200, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(position: Alignment.bottomRight, menuMaxHeight: 120),
    );
    await _open(tester);
    final menu = tester.getRect(find.byType(PlatformGlass));
    final button = tester.getRect(find.byType(ElevatedButton));
    expect(menu.left, greaterThanOrEqualTo(0));
    expect(menu.right, lessThanOrEqualTo(200));
    expect(menu.top, greaterThanOrEqualTo(0));
    expect(menu.bottom, lessThanOrEqualTo(button.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the menu within safe areas and above the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 30, left: 20, right: 20);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(_app(position: Alignment.bottomRight));
    await _open(tester);
    final menu = tester.getRect(find.byType(PlatformGlass));
    expect(menu.left, greaterThanOrEqualTo(20));
    expect(menu.right, lessThanOrEqualTo(380));
    expect(menu.top, greaterThanOrEqualTo(30));
    expect(menu.bottom, lessThanOrEqualTo(340));
    expect(tester.takeException(), isNull);
  });

  testWidgets('anchors the menu to the directional start in RTL', (
    tester,
  ) async {
    await tester.pumpWidget(_app(direction: TextDirection.rtl));
    await _open(tester);
    final menu = tester.getRect(find.byType(PlatformGlass));
    final button = tester.getRect(find.byType(ElevatedButton));
    expect(menu.right, closeTo(button.right, 1));
    expect(menu.top, closeTo(button.bottom + 8, 1));
  });

  testWidgets(
    'native shadow space preserves surface geometry and outside dismissal',
    (tester) async {
      await tester.pumpWidget(_app());
      await _open(tester);
      final nativeType = defaultTargetPlatform == TargetPlatform.iOS
          ? UiKitView
          : AppKitView;
      final menu = tester.getRect(find.byType(PlatformGlass));
      final nativeHost = tester.getRect(find.byType(nativeType).last);
      final trigger = tester.getRect(find.byType(ElevatedButton));

      expect(menu.width, 240);
      expect(menu.top, trigger.bottom + 8);
      expect(menu.left, trigger.left);
      expect(nativeHost, menu.inflate(32));

      // Verify the geometry sent to SwiftUI is inset inside the larger view,
      // while still mapping to the exact Flutter menu surface on screen.
      final surfaceFinder = find.byType(LiquidGlassGroupedSurface);
      final surface = tester.state<LiquidGlassGroupedSurfaceState>(
        surfaceFinder,
      );
      final controller = tester
          .widget<LiquidGlassGroupedSurface>(surfaceFinder)
          .controller;
      final host =
          controller.hostKey.currentContext!.findRenderObject() as RenderBox;
      final description = surface.describeForHost(
        host,
        Offset.zero & host.size,
      )!;
      expect(description['x'], 32);
      expect(description['y'], 32);
      expect(description['width'], menu.width);
      expect(description['height'], menu.height);

      // Shadow space paints outside the menu, but must not become interactive.
      await tester.tapAt(menu.topLeft - const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('First option'), findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets(
    'uses its own native host above the page host on Apple platforms',
    (tester) async {
      await tester.pumpWidget(_app());
      await _open(tester);
      final nativeType = defaultTargetPlatform == TargetPlatform.iOS
          ? UiKitView
          : AppKitView;
      expect(find.byType(nativeType), findsNWidgets(2));
      expect(find.byType(LiquidGlassGroupedSurface), findsOneWidget);
      expect(find.byType(FallbackGlass), findsNothing);
      await tester.tap(find.text('Last option'));
      await tester.pumpAndSettle();
      expect(find.byType(nativeType), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets(
    'uses package fallback glass on non-Apple platforms',
    (tester) async {
      await tester.pumpWidget(_app());
      await _open(tester);
      expect(find.byType(FallbackGlass), findsOneWidget);
      expect(find.byType(UiKitView), findsNothing);
      expect(find.byType(AppKitView), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );
}
