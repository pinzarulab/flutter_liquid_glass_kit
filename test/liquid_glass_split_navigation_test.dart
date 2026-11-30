import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_liquid_glass_kit/flutter_liquid_glass_kit.dart';

const _items = [
  LiquidGlassNavItem(
      icon: Icon(Icons.home_outlined),
      activeIcon: Icon(Icons.home),
      label: 'Home'),
  LiquidGlassNavItem(icon: Icon(Icons.search), label: 'Search'),
  LiquidGlassNavItem(icon: Icon(Icons.favorite_outline), label: 'Saved'),
  LiquidGlassNavItem(
      icon: Icon(Icons.person_outline),
      activeIcon: Icon(Icons.person),
      label: 'Profile',
      badge: 5),
];

void main() {
  for (final layout in LiquidGlassNavBarLayout.values) {
    for (final attachment in LiquidGlassNavBarAttachment.values) {
      for (final direction in TextDirection.values) {
        testWidgets(
            'split $layout $attachment $direction preserves global selection',
            (tester) async {
          var selected = 0;
          var split = true;
          final taps = <int>[];
          late StateSetter update;
          await tester.pumpWidget(MaterialApp(
              home: Directionality(
            textDirection: direction,
            child: LiquidGlassSettingsScope(
              settings: const LiquidGlassSettings(tintColor: Colors.purple),
              child: StatefulBuilder(builder: (context, setState) {
                update = setState;
                return Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width:
                          layout == LiquidGlassNavBarLayout.sidebar ? 200 : 400,
                      height:
                          layout == LiquidGlassNavBarLayout.sidebar ? 400 : 64,
                      child: LiquidGlassNavBar(
                        layout: layout,
                        attachment: attachment,
                        separateLastItem: split,
                        splitGap: 14,
                        sidebarWidth: 200,
                        currentIndex: selected,
                        onTap: (index) {
                          taps.add(index);
                          setState(() => selected = index);
                        },
                        items: _items,
                      ),
                    ));
              }),
            ),
          )));
          await tester.pumpAndSettle();
          expect(find.byType(PlatformGlass), findsNWidgets(2));
          final surfaces = find.byType(PlatformGlass);
          final main = tester.getRect(surfaces.first);
          final last = tester.getRect(surfaces.last);
          if (layout == LiquidGlassNavBarLayout.sidebar) {
            expect(last.top, main.bottom + 14);
          } else if (direction == TextDirection.ltr) {
            expect(last.left, main.right + 14);
          } else {
            expect(last.right + 14, main.left);
          }
          for (final glass in tester.widgetList<PlatformGlass>(surfaces)) {
            expect(glass.settings.tintColor, Colors.purple);
          }
          await tester.tap(find.text('Profile'));
          await tester.pumpAndSettle();
          expect(selected, 3);
          expect(taps, [3]);
          expect(find.byIcon(Icons.person), findsOneWidget);
          expect(find.byIcon(Icons.home_outlined), findsOneWidget);
          expect(find.text('5'), findsOneWidget);
          if (layout == LiquidGlassNavBarLayout.bottom) {
            expect(find.byKey(const ValueKey('liquid-glass-nav-indicator')),
                findsOneWidget);
          }
          await tester.tap(find.text('Search'));
          await tester.pumpAndSettle();
          expect(taps, [3, 1]);
          expect(find.byIcon(Icons.person_outline), findsOneWidget);
          update(() => split = false);
          await tester.pumpAndSettle();
          expect(find.byType(PlatformGlass), findsOneWidget);
          expect(
              tester
                  .widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar))
                  .currentIndex,
              1);
          expect(tester.takeException(), isNull);
        },
            variant: const TargetPlatformVariant({
              TargetPlatform.android,
              TargetPlatform.macOS,
              TargetPlatform.windows,
            }));
      }
    }
  }

  testWidgets('two destinations can split into one-item surfaces',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      bottomNavigationBar: LiquidGlassNavBar(
        separateLastItem: true,
        currentIndex: 1,
        onTap: (_) {},
        items: _items.take(2).toList(),
      ),
    )));
    expect(find.byType(PlatformGlass), findsNWidgets(2));
    expect(find.byKey(const ValueKey('liquid-glass-nav-indicator')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'adaptive iOS forwards split preference to the system tab controller',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LiquidGlassAdaptiveNavigation(
      body: const SizedBox(),
      navigationBar: LiquidGlassNavBar(
        separateLastItem: true,
        currentIndex: 3,
        onTap: (_) {},
        items: _items,
      ),
    )));
    final view = tester.widget<UiKitView>(find.byType(UiKitView));
    final params = view.creationParams! as Map;
    expect(params['separateLastItem'], isTrue);
    expect(params['currentIndex'], 3);
    expect((params['items'] as List).length, 4);
    expect(view.viewType, 'flutter_liquid_glass_kit/system_navigation');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
