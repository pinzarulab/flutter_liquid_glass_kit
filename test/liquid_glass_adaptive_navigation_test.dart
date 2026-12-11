import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';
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
            layout: LiquidGlassNavBarLayout.sidebar,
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

  for (final layout in LiquidGlassNavBarLayout.values) {
    testWidgets('mobile keeps $layout at bottom after unfolding',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var selected = 0;
      await tester.pumpWidget(MaterialApp(
          home: StatefulBuilder(
              builder: (context, setState) => LiquidGlassAdaptiveNavigation(
                    body:
                        const Material(child: Column(children: [TextField()])),
                    sidebarSide: LiquidGlassNavBarSide.right,
                    navigationBar: LiquidGlassNavBar(
                        layout: layout,
                        animationStyle: LiquidGlassNavBarAnimationStyle.fade,
                        currentIndex: selected,
                        onTap: (index) => setState(() => selected = index),
                        items: _items),
                  ))));
      final fieldState = tester.state(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Keep draft');
      FocusManager.instance.primaryFocus?.unfocus();
      for (final size in [
        const Size(844, 700),
        const Size(1200, 800),
        const Size(390, 844)
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final bar =
            tester.widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar));
        expect(bar.layout, LiquidGlassNavBarLayout.bottom);
        final rect = tester.getRect(find.byType(LiquidGlassNavBar));
        expect(rect.height, 64);
        expect(rect.bottom, size.height - 16);
        expect(tester.state(find.byType(TextField)), same(fieldState));
        expect(find.text('Keep draft'), findsOneWidget);
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        expect(
            find.byWidgetPredicate((widget) =>
                widget is UiKitView &&
                widget.viewType == 'flutter_liquid_glass_kit/native_nav_bar'),
            findsOneWidget);
      } else {
        await tester.tap(find.text('Saved'));
        await tester.pumpAndSettle();
        expect(selected, 1);
      }
      expect(tester.takeException(), isNull);
    },
        variant: const TargetPlatformVariant(
            {TargetPlatform.android, TargetPlatform.iOS}));
  }

  testWidgets('iOS keeps a native layout host alongside the compact bottom bar',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LiquidGlassAdaptiveNavigation(
            body: const SizedBox(),
            navigationBar: LiquidGlassNavBar(
                currentIndex: 0, onTap: (_) {}, items: _items))));
    final views = tester.widgetList<UiKitView>(find.byType(UiKitView));
    expect(
        views.map((view) => view.viewType),
        containsAll([
          'flutter_liquid_glass_kit/native_nav_bar',
          'flutter_liquid_glass_kit/system_navigation',
        ]));
    final bottom = find.byWidgetPredicate((widget) =>
        widget is UiKitView &&
        widget.viewType == 'flutter_liquid_glass_kit/native_nav_bar');
    final bar = tester.getRect(find.byType(LiquidGlassNavBar));
    final padding = (tester.widget<UiKitView>(bottom).creationParams
        as Map)['effectPadding'] as double;
    expect(bar.height, 64);
    expect(bar.bottom, 584);
    expect(padding, greaterThan(0));
    expect(tester.getRect(bottom), bar.inflate(padding));
    // System Duo host must stay behind and hit-test transparent while
    // horizontal so it never steals taps or slides from native_nav_bar.
    expect(views.first.viewType, 'flutter_liquid_glass_kit/system_navigation');
    expect(
        views.first.hitTestBehavior, PlatformViewHitTestBehavior.transparent);
    expect(views.last.viewType, 'flutter_liquid_glass_kit/native_nav_bar');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
      'native iOS bottom bar wins tap and horizontal slide gestures without blocking nearby body touches',
      (tester) async {
    final platformCalls = <MethodCall>[];
    final createdViews = <String, int>{};
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      platformCalls.add(call);
      if (call.method == 'create') {
        final args = call.arguments as Map;
        final viewType = args['viewType'] as String;
        final id = args['id'] as int;
        createdViews['$viewType#$id'] = id;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, null));

    var bodyTaps = 0;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(),
      home: LiquidGlassAdaptiveNavigation(
        gap: 8,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            key: const ValueKey('nearby-body-button'),
            behavior: HitTestBehavior.opaque,
            onTap: () => bodyTaps++,
            child: const SizedBox(width: 200, height: 24),
          ),
        ),
        navigationBar: LiquidGlassNavBar(
          separateLastItem: true,
          currentIndex: 0,
          onTap: (_) {},
          items: const [
            LiquidGlassNavItem(icon: Icon(Icons.home), label: 'Home'),
            LiquidGlassNavItem(icon: Icon(Icons.search), label: 'Search'),
            LiquidGlassNavItem(icon: Icon(Icons.favorite), label: 'Saved'),
            LiquidGlassNavItem(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final navViews = tester
        .widgetList<UiKitView>(find.byType(UiKitView))
        .where((view) =>
            view.viewType == 'flutter_liquid_glass_kit/native_nav_bar')
        .toList();
    expect(navViews, hasLength(2));
    expect((navViews.first.creationParams as Map)['dark'], isTrue);

    final createCalls = platformCalls
        .where((call) =>
            call.method == 'create' &&
            (call.arguments as Map)['viewType'] ==
                'flutter_liquid_glass_kit/native_nav_bar')
        .toList();
    final mainId = (createCalls.first.arguments as Map)['id'] as int;
    final lastId = (createCalls.last.arguments as Map)['id'] as int;

    final barRect = tester.getRect(find.byType(LiquidGlassNavBar));

    // 1. Horizontal slide across the main native bar must immediately accept
    // the gesture on the main bar and never reject it or hand it to Duo host.
    platformCalls.clear();
    final slide = await tester.startGesture(
      Offset(barRect.left + 40, barRect.center.dy),
    );
    await slide.moveBy(const Offset(120, 0));
    await tester.pump();
    await slide.up();
    await tester.pump();

    expect(
      platformCalls.any((call) =>
          call.method == 'acceptGesture' &&
          (call.arguments as Map)['id'] == mainId),
      isTrue,
    );
    expect(
      platformCalls.any((call) =>
          call.method == 'rejectGesture' &&
          (call.arguments as Map)['id'] == mainId),
      isFalse,
    );

    // 2. Tap on the separated trailing item must accept on the trailing bar,
    // even where the main bar's 24pt effectPadding overlaps across splitGap.
    platformCalls.clear();
    await tester.tapAt(Offset(barRect.right - 20, barRect.center.dy));
    await tester.pump();

    expect(
      platformCalls.any((call) =>
          call.method == 'acceptGesture' &&
          (call.arguments as Map)['id'] == lastId),
      isTrue,
    );
    expect(
      platformCalls.any((call) =>
          call.method == 'rejectGesture' &&
          (call.arguments as Map)['id'] == lastId),
      isFalse,
    );

    // 3. Tapping inside the 24pt effectPadding above the bar still reaches
    // Flutter body widgets normally.
    await tester.tap(find.byKey(const ValueKey('nearby-body-button')));
    await tester.pump();
    expect(bodyTaps, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
      'Duo follows the native status-bar edge and preserves content through poses',
      (tester) async {
    var selected = 0;
    await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
            builder: (context, setState) => LiquidGlassAdaptiveNavigation(
                sidebarSide: LiquidGlassNavBarSide.left,
                contentMaxWidth: 560,
                body: const Material(child: Column(children: [TextField()])),
                navigationBar: LiquidGlassNavBar(
                    animationStyle: LiquidGlassNavBarAnimationStyle.fade,
                    separateLastItem: true,
                    currentIndex: selected,
                    onTap: (index) => setState(() => selected = index),
                    items: _items)))));
    final system = find.byWidgetPredicate((widget) =>
        widget is UiKitView &&
        widget.viewType == 'flutter_liquid_glass_kit/system_navigation');
    final view = tester.widget<UiKitView>(system);
    expect((view.creationParams as Map)['separateLastItem'], true);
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
    Future<void> send(String method, Object args) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          name,
          const StandardMethodCodec()
              .encodeMethodCall(MethodCall(method, args)),
          (_) {});
      await tester.pumpAndSettle();
    }

    final fieldState = tester.state(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Keep draft');
    FocusManager.instance.primaryFocus?.unfocus();
    // UIKit reserves the right edge below the status bar, overriding the
    // desktop sidebar-side setting. The custom bottom dock must disappear.
    await send('layout', {
      'contentFrame': [0, 24, 700, 550],
      'vertical': true
    });
    var field = tester.getRect(find.byType(TextField));
    expect(field.top, 40);
    expect(field.right, lessThanOrEqualTo(684));
    expect(find.byType(LiquidGlassNavBar), findsNothing);
    expect(find.byType(UiKitView), findsOneWidget);
    await send('tap', 1);
    expect(selected, 1);
    expect(
        updates.any((call) =>
            call.method == 'update' &&
            (call.arguments as Map)['currentIndex'] == 1),
        true);
    // A left-hand Split View app receives left-side native controls.
    await send('layout', {
      'contentFrame': [100, 24, 700, 550],
      'vertical': true
    });
    field = tester.getRect(find.byType(TextField));
    expect(field.left, greaterThanOrEqualTo(116));
    expect(tester.state(find.byType(TextField)), same(fieldState));
    // Horizontal system placement restores the native split bottom bar.
    await send('layout', {
      'contentFrame': [0, 24, 800, 480],
      'vertical': false
    });
    expect(find.byType(LiquidGlassNavBar), findsOneWidget);
    expect(
        tester
            .widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar))
            .currentIndex,
        1);
    expect(tester.state(find.byType(TextField)), same(fieldState));
    expect(find.text('Keep draft'), findsOneWidget);
    expect(find.byKey(const ValueKey('liquid-glass-nav-highlight-opacity')),
        findsNothing);
    expect(
        find.byWidgetPredicate((widget) =>
            widget is UiKitView &&
            widget.viewType == 'flutter_liquid_glass_kit/native_nav_bar'),
        findsNWidgets(2));
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  for (final side in LiquidGlassNavBarSide.values) {
    for (final direction in TextDirection.values) {
      testWidgets('desktop honors $side in $direction at every width',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(MaterialApp(
            home: Directionality(
                textDirection: direction,
                child: LiquidGlassAdaptiveNavigation(
                    sidebarSide: side,
                    contentMaxWidth: 560,
                    body: const SizedBox(key: ValueKey('content')),
                    navigationBar: LiquidGlassNavBar(
                        layout: LiquidGlassNavBarLayout.sidebar,
                        sidebarWidth: 120,
                        currentIndex: 0,
                        onTap: (_) {},
                        items: _items)))));
        for (final width in [1200.0, 600.0, 250.0]) {
          tester.view.physicalSize = Size(width, 800);
          await tester.pumpAndSettle();
          final nav = tester.getRect(find.byType(LiquidGlassNavBar));
          final content = tester.getRect(find.byKey(const ValueKey('content')));
          final left = side == LiquidGlassNavBarSide.left ||
              side == LiquidGlassNavBarSide.start &&
                  direction == TextDirection.ltr ||
              side == LiquidGlassNavBarSide.end &&
                  direction == TextDirection.rtl;
          expect(nav.width, 120);
          expect(nav.left, left ? 16 : width - 136);
          expect(content.width, lessThanOrEqualTo(560));
          if (left) {
            expect(content.left, greaterThanOrEqualTo(nav.right + 16));
          } else {
            expect(content.right, lessThanOrEqualTo(nav.left - 16));
          }
          expect(
              tester
                  .widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar))
                  .layout,
              LiquidGlassNavBarLayout.sidebar);
          expect(tester.takeException(), isNull);
        }
      },
          variant: const TargetPlatformVariant(
              {TargetPlatform.macOS, TargetPlatform.windows}));
    }
  }

  testWidgets('desktop bottom stays bottom despite free side margins',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LiquidGlassAdaptiveNavigation(
            contentMaxWidth: 300,
            body: const SizedBox(key: ValueKey('content')),
            navigationBar: LiquidGlassNavBar(
                currentIndex: 0, onTap: (_) {}, items: _items))));
    final nav = tester.getRect(find.byType(LiquidGlassNavBar));
    final content = tester.getRect(find.byKey(const ValueKey('content')));
    expect(nav.height, 64);
    expect(content.bottom + 16, nav.top);
    expect(content.width, 300);
  },
      variant: const TargetPlatformVariant(
          {TargetPlatform.macOS, TargetPlatform.windows}));

  for (final respectSafeArea in [true, false]) {
    testWidgets('consumes keyboard and safe area: $respectSafeArea',
        (tester) async {
      late MediaQueryData contentMedia;
      await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
              data: const MediaQueryData(
                  padding: EdgeInsets.fromLTRB(40, 20, 80, 30),
                  viewInsets: EdgeInsets.only(bottom: 200)),
              child: LiquidGlassAdaptiveNavigation(
                  respectSafeArea: respectSafeArea,
                  body: Builder(builder: (context) {
                    contentMedia = MediaQuery.of(context);
                    return const SizedBox(key: ValueKey('content'));
                  }),
                  navigationBar: LiquidGlassNavBar(
                      currentIndex: 0, onTap: (_) {}, items: _items)))));
      final nav = tester.getRect(find.byType(LiquidGlassNavBar));
      final content = tester.getRect(find.byKey(const ValueKey('content')));
      expect(nav.bottom, 384);
      expect(content.bottom + 16, nav.top);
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
