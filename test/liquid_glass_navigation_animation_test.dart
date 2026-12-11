import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_liquid_glass_kit/flutter_liquid_glass_kit.dart';

const _items = [
  LiquidGlassNavItem(icon: Icon(Icons.home), label: 'Home'),
  LiquidGlassNavItem(icon: Icon(Icons.search), label: 'Search'),
  LiquidGlassNavItem(icon: Icon(Icons.person), label: 'Profile'),
];
const _opacityKey = ValueKey('liquid-glass-nav-highlight-opacity');
const _indicatorKey = ValueKey('liquid-glass-nav-indicator');

Future<void> _mount(WidgetTester tester,
    {bool split = false,
    bool reduceMotion = false,
    LiquidGlassNavBarLayout layout = LiquidGlassNavBarLayout.bottom}) async {
  var selected = 0;
  await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: StatefulBuilder(
              builder: (context, setState) => Center(
                      child: SizedBox(
                    width: 400,
                    height:
                        layout == LiquidGlassNavBarLayout.sidebar ? 400 : 64,
                    child: LiquidGlassNavBar(
                        layout: layout,
                        separateLastItem: split,
                        animationStyle: LiquidGlassNavBarAnimationStyle.fade,
                        animationDuration: const Duration(milliseconds: 400),
                        currentIndex: selected,
                        onTap: (index) => setState(() => selected = index),
                        items: _items),
                  ))))));
  await tester.pumpAndSettle();
}

double _opacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.byKey(_opacityKey)).opacity;

void main() {
  testWidgets('fade hides the old highlight before revealing the new one',
      (tester) async {
    await _mount(tester);
    final oldRect = tester.getRect(find.byKey(_indicatorKey));
    expect(_opacity(tester), 1);
    await tester.tap(find.text('Search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), allOf(greaterThan(0), lessThan(1)));
    final shrinking = tester.getRect(find.byKey(_indicatorKey));
    expect(shrinking.center, oldRect.center);
    expect(shrinking.width, lessThan(oldRect.width));
    expect(shrinking.height, lessThan(oldRect.height));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), 0);
    final newRect = tester.getRect(find.byKey(_indicatorKey));
    expect(newRect.left, greaterThan(oldRect.right));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), allOf(greaterThan(0), lessThan(1)));
    final growing = tester.getRect(find.byKey(_indicatorKey));
    expect(growing.center, newRect.center);
    expect(growing.width, greaterThan(newRect.width));
    // Destination widgets and the glass surface retain their full opacity.
    expect(
        find.ancestor(
            of: find.text('Search'), matching: find.byKey(_opacityKey)),
        findsNothing);
    expect(
        find.ancestor(
            of: find.byType(PlatformGlass), matching: find.byKey(_opacityKey)),
        findsNothing);
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
    expect(tester.takeException(), isNull);
  },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows
      }));

  testWidgets('sliding enlarges the highlight and settles without fading',
      (tester) async {
    await _mount(tester);
    final indicator = find.byKey(_indicatorKey);
    final resting = tester.getRect(indicator);
    final gesture = await tester.startGesture(resting.center);
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(70, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final sliding = tester.getRect(indicator);
    expect(sliding.width, greaterThan(resting.width));
    expect(sliding.height, greaterThan(resting.height));
    expect(_opacity(tester), 1);

    final target = tester.getCenter(find.text('Search')).dx;
    await gesture.up();
    await tester.pump();
    expect(tester.getCenter(indicator).dx, closeTo(sliding.center.dx, 0.001));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(indicator).dx,
        inExclusiveRange(sliding.center.dx, target));
    expect(_opacity(tester), 1);
    for (var frame = 0; frame < 3; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(_opacity(tester), 1);
      expect(tester.getRect(indicator).width,
          greaterThanOrEqualTo(resting.width - 0.001));
    }
    expect(tester.getCenter(indicator).dx, closeTo(target, 0.001));
    expect(tester.getRect(indicator).width, closeTo(resting.width, 0.001));
    expect(tester.getRect(indicator).height, closeTo(resting.height, 0.001));
  });

  testWidgets(
      'rapid taps preserve opacity and finish at the latest destination',
      (tester) async {
    await _mount(tester);
    await tester.tap(find.text('Search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final opacity = _opacity(tester);
    final rect = tester.getRect(find.byKey(_indicatorKey));
    await tester.tap(find.text('Profile'));
    await tester.pump();
    expect(_opacity(tester), closeTo(opacity, 0.001));
    expect(tester.getRect(find.byKey(_indicatorKey)), rect);
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
    expect(tester.getCenter(find.byKey(_indicatorKey)).dx,
        closeTo(tester.getCenter(find.text('Profile')).dx, 0.1));
  });

  testWidgets('split highlight fades between separate surfaces',
      (tester) async {
    await _mount(tester, split: true);
    List<double> values() => tester
        .widgetList<Opacity>(find.byKey(_opacityKey))
        .map((w) => w.opacity)
        .toList();
    expect(values(), [1, 0]);
    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(values().first, allOf(greaterThan(0), lessThan(1)));
    expect(values().last, 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(values(), [0, 0]);
    await tester.pumpAndSettle();
    expect(values(), [0, 1]);
  });

  for (final layout in LiquidGlassNavBarLayout.values) {
    testWidgets('Reduce Motion makes $layout selection immediate',
        (tester) async {
      await _mount(tester, reduceMotion: true, layout: layout);
      await tester.tap(find.text('Profile'));
      await tester.pump();
      if (layout == LiquidGlassNavBarLayout.bottom) {
        expect(_opacity(tester), 1);
        expect(tester.getCenter(find.byKey(_indicatorKey)).dx,
            closeTo(tester.getCenter(find.text('Profile')).dx, 0.1));
      } else {
        final opacities = tester.widgetList<Opacity>(find.descendant(
            of: find.byType(LiquidGlassNavBar),
            matching: find.byType(Opacity)));
        expect(opacities.map((w) => w.opacity), [0, 0, 1]);
      }
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }

  testWidgets('sidebar fade uses the same two phases', (tester) async {
    await _mount(tester, layout: LiquidGlassNavBarLayout.sidebar);
    List<double> values() => tester
        .widgetList<Opacity>(find.descendant(
            of: find.byType(LiquidGlassNavBar), matching: find.byType(Opacity)))
        .map((w) => w.opacity)
        .toList();
    expect(values(), [1, 0, 0]);
    await tester.tap(find.text('Search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(values().first, allOf(greaterThan(0), lessThan(1)));
    expect(values()[1], 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(values(), [0, 0, 0]);
    await tester.pumpAndSettle();
    expect(values(), [0, 1, 0]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('mobile floating wrapper ignores sidebar placement',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Stack(children: [
      LiquidGlassFloatingNavBar(
          child: LiquidGlassNavBar(
              layout: LiquidGlassNavBarLayout.sidebar,
              animationStyle: LiquidGlassNavBarAnimationStyle.fade,
              currentIndex: 0,
              onTap: (_) {},
              items: _items))
    ])));
    final rect = tester.getRect(find.byType(LiquidGlassNavBar));
    expect(rect.height, 64);
    expect(rect.width, 760);
    expect(rect.bottom, 584);
  });
}
