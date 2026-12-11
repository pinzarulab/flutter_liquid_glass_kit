// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_liquid_glass_kit/flutter_liquid_glass_kit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:example/app.dart';

void main() {
  testWidgets(
    'resizing preserves the configured desktop layout and selection',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(
        tester.widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar)).layout,
        LiquidGlassNavBarLayout.sidebar,
      );

      await tester.tap(find.text('Attached'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<LiquidGlassNavBar>(find.byType(LiquidGlassNavBar))
            .attachment,
        LiquidGlassNavBarAttachment.attached,
      );
      expect(tester.getRect(find.byType(LiquidGlassNavBar)).left, 0);
      await tester.tap(find.text('Floating'));
      await tester.pumpAndSettle();

      // The SDK's byTooltip finder targets the legacy Flutter Tooltip type.
      await tester.tap(find.byWidgetPredicate(
        (widget) => widget is Tooltip && widget.message == 'Saved',
      ));
      await tester.pumpAndSettle();
      expect(find.text('Saved Surfaces'), findsOneWidget);

      tester.view.physicalSize = const Size(600, 800);
      await tester.pumpAndSettle();
      final navBar = tester.widget<LiquidGlassNavBar>(
        find.byType(LiquidGlassNavBar),
      );
      expect(navBar.layout, LiquidGlassNavBarLayout.sidebar);
      expect(navBar.currentIndex, 2);
      expect(find.text('Saved Surfaces'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('renders the Liquid Glass showcase', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Liquid Glass Kit'), findsOneWidget);
    expect(find.text('Glass Card'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Explore Glass'), findsOneWidget);

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Saved Surfaces'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('keeps backdrop groups inside individual pages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    var pageViewHasBackdropGroupAncestor = false;
    tester.element(find.byType(PageView)).visitAncestorElements((element) {
      if (element.widget is LiquidGlassBackdropGroup) {
        pageViewHasBackdropGroupAncestor = true;
      }
      return true;
    });

    expect(pageViewHasBackdropGroupAncestor, isFalse);
    expect(find.byType(LiquidGlassBackdropGroup), findsWidgets);
  });

  testWidgets('handles fast navigation taps without switcher key errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    for (final label in ['Search', 'Saved', 'Profile', 'Home', 'Saved']) {
      await tester.tap(find.text(label).last);
      await tester.pump(const Duration(milliseconds: 40));
    }

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Saved Surfaces'), findsOneWidget);
  });

  testWidgets('jumping over a page keeps the target nav item selected', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Saved'));
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('Explore Glass'), findsNothing);

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Saved Surfaces'), findsOneWidget);
  });
}
