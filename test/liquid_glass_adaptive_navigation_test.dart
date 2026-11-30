import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_liquid_glass_kit/flutter_liquid_glass_kit.dart';
import 'package:flutter_liquid_glass_kit/src/fallback_glass.dart';

const _items = [
  LiquidGlassNavItem(icon: Icon(Icons.home), label: 'Home'),
  LiquidGlassNavItem(icon: Icon(Icons.favorite), label: 'Saved', badge: 3),
];

const _platforms = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.macOS,
  TargetPlatform.windows,
});

void main() {
  testWidgets(
      'iOS uses a system tab controller and receives native layout and taps',
      (tester) async {
    var selected = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: StatefulBuilder(builder: (context, setState) {
        return LiquidGlassAdaptiveNavigation(
          body: const TextField(),
          navigationBar: LiquidGlassNavBar(
            currentIndex: selected,
            onTap: (index) => setState(() => selected = index),
            items: _items,
          ),
        );
      })),
    ));
    final view = tester.widget<UiKitView>(find.byType(UiKitView));
    expect(view.viewType, 'flutter_liquid_glass_kit/system_navigation');
    expect(view.hitTestBehavior, PlatformViewHitTestBehavior.translucent);
    expect(find.byType(PlatformGlass), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    const name = 'flutter_liquid_glass_kit/system_navigation_987';
    const channel = MethodChannel(name);
    final updates = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      updates.add(call);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    view.onPlatformViewCreated!(987);
    Future<void> send(String method, Object value) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        name,
        const StandardMethodCodec().encodeMethodCall(MethodCall(method, value)),
        (_) {},
      );
      await tester.pump();
    }

    await send('layout', <double>[0, 24, 700, 550]);
    final body = tester.getRect(find.byType(TextField));
    expect(body.right, lessThanOrEqualTo(700));
    expect(body.top, 40);
    await tester.enterText(find.byType(TextField), 'Keep draft');
    await send('tap', 1);
    expect(selected, 1);
    expect(find.text('Keep draft'), findsOneWidget);
    expect(
        updates.any((call) =>
            call.method == 'update' &&
            (call.arguments as Map)['currentIndex'] == 1),
        isTrue);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  for (final attachment in LiquidGlassNavBarAttachment.values) {
    testWidgets(
        '$attachment desktop sidebar has matching corners and no shadow',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
        body: LiquidGlassAdaptiveNavigation(
          contentMaxWidth: 400,
          body: const SizedBox(),
          navigationBar: LiquidGlassNavBar(
            attachment: attachment,
            sidebarWidth: 120,
            currentIndex: 0,
            onTap: (_) {},
            items: _items,
          ),
        ),
      )));
      final bar =
          tester.widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar));
      expect(
          bar.borderRadius,
          BorderRadius.circular(
              attachment == LiquidGlassNavBarAttachment.attached ? 0 : 20));
      final surface = tester.widget<PlatformGlass>(find.byType(PlatformGlass));
      expect(surface.settings.shadowOpacity, 0);
      expect(surface.nativeGlassEnabled,
          attachment != LiquidGlassNavBarAttachment.attached);
      final button = tester.widget<TextButton>(find.byType(TextButton).first);
      final shape = button.style!.shape!.resolve({})! as RoundedRectangleBorder;
      expect(
          shape.borderRadius,
          BorderRadius.circular(
              attachment == LiquidGlassNavBarAttachment.attached ? 8 : 12));
      final rect = tester.getRect(find.byType(LiquidGlassNavBar));
      if (attachment == LiquidGlassNavBarAttachment.attached) {
        expect(rect.left, 0);
        expect(rect.top, 0);
        expect(rect.bottom, 600);
      } else {
        expect(rect.left, 16);
        expect(rect.top, 16);
        expect(rect.bottom, 584);
      }
      if (Theme.of(tester.element(find.byType(LiquidGlassNavBar))).platform ==
          TargetPlatform.windows) {
        expect(
            tester
                .widget<FallbackGlass>(find.byType(FallbackGlass))
                .settings
                .shadowOpacity,
            0);
      }
      expect(tester.takeException(), isNull);
    },
        variant: const TargetPlatformVariant({
          TargetPlatform.macOS,
          TargetPlatform.windows,
        }));
  }

  for (final direction in TextDirection.values) {
    for (final alignment in [
      Alignment.centerLeft,
      Alignment.centerRight,
      Alignment.center
    ]) {
      testWidgets('uses the free margin for $alignment in $direction',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: 800,
                height: 600,
                child: LiquidGlassAdaptiveNavigation(
                  contentAlignment: alignment,
                  body: const SizedBox(key: ValueKey('content')),
                  navigationBar: LiquidGlassNavBar(
                    sidebarWidth: 72,
                    showLabels: false,
                    currentIndex: 0,
                    onTap: (_) {},
                    items: _items,
                  ),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final nav = tester.getRect(find.byType(LiquidGlassNavBar));
        final content = tester.getRect(find.byKey(const ValueKey('content')));
        expect(
            tester
                .widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar))
                .layout,
            LiquidGlassNavBarLayout.sidebar);
        expect(nav.width, 72);
        expect(content.width, 560);
        final expectLeft = alignment == Alignment.centerRight ||
            (alignment == Alignment.center &&
                defaultTargetPlatform != TargetPlatform.iOS &&
                direction == TextDirection.ltr);
        if (expectLeft) {
          expect(nav.right + 16, lessThanOrEqualTo(content.left));
        } else {
          expect(nav.left, greaterThanOrEqualTo(content.right + 16));
        }
        expect(tester.takeException(), isNull);
      }, variant: _platforms);
    }
  }

  testWidgets('uses bottom when wide content leaves no free side',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LiquidGlassAdaptiveNavigation(
        contentMaxWidth: 760,
        body: const SizedBox(key: ValueKey('content')),
        navigationBar: LiquidGlassNavBar(
          sidebarWidth: 72,
          currentIndex: 0,
          onTap: (_) {},
          items: _items,
        ),
      ),
    ));
    final nav = tester.getRect(find.byType(LiquidGlassNavBar));
    final content = tester.getRect(find.byKey(const ValueKey('content')));
    expect(
        tester.widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar)).layout,
        LiquidGlassNavBarLayout.bottom);
    expect(content.bottom + 16, nav.top);
    expect(content.width, 760);
    expect(tester.takeException(), isNull);
  }, variant: _platforms);

  testWidgets('folding preserves page state, selection and bottom labels',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var selected = 0;
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(builder: (context, setState) {
        return LiquidGlassAdaptiveNavigation(
          sidebarShowLabels: false,
          body: const Material(child: Column(children: [TextField()])),
          navigationBar: LiquidGlassNavBar(
            sidebarWidth: 72,
            currentIndex: selected,
            onTap: (index) => setState(() => selected = index),
            items: _items,
          ),
        );
      }),
    ));
    LiquidGlassNavBar nav() => tester.widget(find.byType(LiquidGlassNavBar));
    expect(nav().layout, LiquidGlassNavBarLayout.bottom);
    expect(nav().showLabels, isTrue);
    final isIOS =
        Theme.of(tester.element(find.byType(LiquidGlassAdaptiveNavigation)))
                .platform ==
            TargetPlatform.iOS;
    if (isIOS) {
      expect(tester.widget<UiKitView>(find.byType(UiKitView)).viewType,
          'flutter_liquid_glass_kit/native_nav_bar');
    }
    final fieldState = tester.state(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Keep my draft');
    FocusManager.instance.primaryFocus?.unfocus();

    tester.view.physicalSize = const Size(844, 700);
    await tester.pumpAndSettle();
    expect(nav().layout, LiquidGlassNavBarLayout.sidebar);
    expect(nav().showLabels, isFalse);
    if (isIOS) {
      expect(tester.widget<UiKitView>(find.byType(UiKitView)).viewType,
          'flutter_liquid_glass_kit/glass_surface');
    }
    expect(tester.state(find.byType(TextField)), same(fieldState));
    expect(find.text('Keep my draft'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(nav().currentIndex, 1);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(nav().layout, LiquidGlassNavBarLayout.bottom);
    expect(nav().showLabels, isTrue);
    expect(nav().currentIndex, 1);
    expect(tester.state(find.byType(TextField)), same(fieldState));
    expect(find.text('Keep my draft'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: _platforms);

  testWidgets('sidebar fits exactly and falls back below the space threshold',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(768, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(MaterialApp(
      home: LiquidGlassAdaptiveNavigation(
        body: const SizedBox(),
        navigationBar: LiquidGlassNavBar(
          sidebarWidth: 72,
          showLabels: false,
          currentIndex: 0,
          onTap: (_) {},
          items: _items,
        ),
      ),
    ));
    expect(
        tester.widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar)).layout,
        LiquidGlassNavBarLayout.sidebar);
    tester.view.physicalSize = const Size(767, 700);
    await tester.pumpAndSettle();
    expect(
        tester.widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar)).layout,
        LiquidGlassNavBarLayout.bottom);
    expect(tester.takeException(), isNull);
  }, variant: _platforms);

  for (final respectSafeArea in [true, false]) {
    testWidgets(
        'avoids keyboard and consumes insets: safe area $respectSafeArea',
        (tester) async {
      late MediaQueryData contentMedia;
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            padding: EdgeInsets.fromLTRB(40, 20, 80, 30),
            viewInsets: EdgeInsets.only(bottom: 200),
          ),
          child: LiquidGlassAdaptiveNavigation(
            respectSafeArea: respectSafeArea,
            contentAlignment: Alignment.centerLeft,
            contentMaxWidth: 400,
            body: Builder(builder: (context) {
              contentMedia = MediaQuery.of(context);
              return const SizedBox(key: ValueKey('content'));
            }),
            navigationBar: LiquidGlassNavBar(
              sidebarWidth: 72,
              showLabels: false,
              currentIndex: 0,
              onTap: (_) {},
              items: _items,
            ),
          ),
        ),
      ));
      final nav = tester.getRect(find.byType(LiquidGlassNavBar));
      final content = tester.getRect(find.byKey(const ValueKey('content')));
      expect(content.left, respectSafeArea ? 56 : 16);
      expect(nav.right, respectSafeArea ? 704 : 784);
      expect(nav.top, respectSafeArea ? 36 : 16);
      expect(nav.bottom, 384);
      expect(content.bottom, 384);
      expect(contentMedia.viewInsets, EdgeInsets.zero);
      expect(
          contentMedia.padding,
          respectSafeArea
              ? EdgeInsets.zero
              : const EdgeInsets.fromLTRB(40, 20, 80, 30));
      expect(tester.takeException(), isNull);
    }, variant: _platforms);
  }
}
