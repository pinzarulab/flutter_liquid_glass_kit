import 'dart:convert';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_liquid_glass_kit/flutter_liquid_glass_kit.dart';

// Opaque red 1px image. The native icon must preserve its source color rather
// than becoming an SF Symbol or a system-tinted template.
final _redPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==');

Future<void> _waitForIcons(WidgetTester tester, List<MethodCall> calls,
    bool Function(List<Map>) ready) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
    if (calls.where((call) => call.method == 'update').any((call) =>
        ready(((call.arguments as Map)['items'] as List).cast<Map>()))) {
      return;
    }
    expect(tester.takeException(), isNull);
  }
  fail('Native icon PNGs were not sent to the platform view.');
}

void main() {
  final nativeCalls = <MethodCall>[];
  final channels = <MethodChannel>[];
  setUp(() {
    nativeCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') {
        final args = call.arguments as Map;
        final type = args['viewType'] as String;
        if (type.endsWith('/native_nav_bar') ||
            type.endsWith('/system_navigation')) {
          final channel = MethodChannel('${type}_${args['id']}');
          channels.add(channel);
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, (call) async {
            nativeCalls.add(call);
            return null;
          });
        }
      }
      return null;
    });
  });
  tearDown(() {
    for (final channel in channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    }
    channels.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, null);
  });
  testWidgets(
      'native bottom tabs receive image widgets and distinct active icons',
      (tester) async {
    final calls = nativeCalls;
    var selected = 0;
    await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
                    bottomNavigationBar: LiquidGlassNavBar(
                        currentIndex: selected,
                        onTap: (index) => setState(() => selected = index),
                        items: [
                      LiquidGlassNavItem(
                          icon: Image.memory(_redPng),
                          activeIcon: const ColoredBox(
                              color: Colors.blue, child: SizedBox.expand()),
                          label: 'Start'),
                      const LiquidGlassNavItem(
                          icon: Icon(Icons.call), label: 'Calls'),
                    ])))));

    await _waitForIcons(
        tester,
        calls,
        (items) => items.every((item) =>
            item['iconPng'] != null && item['selectedIconPng'] != null));
    final params =
        (calls.lastWhere((call) => call.method == 'update').arguments as Map);
    final items = (params['items'] as List).cast<Map>();
    expect(items.first['iosSystemImage'], isNull);
    expect(items.first['iconPng'], isA<Uint8List>());
    expect(items.first['selectedIconPng'], isA<Uint8List>());
    expect(items.first['iconScale'], 3);
    expect(items.first['label'], 'Start');
    // Decode the actual data sent to UIKit, not just its presence.
    await tester.runAsync(() async {
      final codec = await ui
          .instantiateImageCodec(items.first['selectedIconPng'] as Uint8List);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 75);
      expect(frame.image.height, 75);
      final rgba = await frame.image.toByteData();
      const offset = (37 * 75 + 37) * 4;
      expect(rgba!.getUint8(offset + 2), (Colors.blue.toARGB32() & 0xff));
      expect(rgba.getUint8(offset + 3), 255);
      frame.image.dispose();
      codec.dispose();
      final sourceCodec =
          await ui.instantiateImageCodec(items.first['iconPng'] as Uint8List);
      final source = await sourceCodec.getNextFrame();
      final sourceRgba = await source.image.toByteData();
      expect(sourceRgba!.getUint8(offset), 255);
      expect(sourceRgba.getUint8(offset + 1), 0);
      expect(sourceRgba.getUint8(offset + 2), 0);
      expect(sourceRgba.getUint8(offset + 3), 255);
      source.image.dispose();
      sourceCodec.dispose();
    });
    expect(items.first['iconPng'],
        isNot(orderedEquals(items.first['selectedIconPng'] as Uint8List)));
    // The source widget is mounted only in the detached icon tree.
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
      'Duo native host receives custom Flutter icons and respects SF Symbol overrides',
      (tester) async {
    final calls = nativeCalls;
    await tester.pumpWidget(MaterialApp(
        home: LiquidGlassAdaptiveNavigation(
            body: const SizedBox(),
            navigationBar: LiquidGlassNavBar(
                animationStyle: LiquidGlassNavBarAnimationStyle.fade,
                currentIndex: 0,
                onTap: (_) {},
                items: [
                  LiquidGlassNavItem(
                      icon: SizedBox.square(
                          dimension: 24, child: Image.memory(_redPng)),
                      label: 'Inbox'),
                  const LiquidGlassNavItem(
                      icon: Icon(Icons.call),
                      iosSystemImage: 'phone',
                      iosSelectedSystemImage: 'phone.fill',
                      label: 'Calls'),
                ]))));
    final system = find.byWidgetPredicate((widget) =>
        widget is UiKitView &&
        widget.viewType == 'flutter_liquid_glass_kit/system_navigation');
    expect(system, findsOneWidget);
    await _waitForIcons(
        tester,
        calls,
        (items) =>
            items.first['iconPng'] != null &&
            items.first['selectedIconPng'] != null);
    final items = ((calls.lastWhere((call) => call.method == 'update').arguments
            as Map)['items'] as List)
        .cast<Map>();
    expect(items.last['iosSystemImage'], 'phone');
    expect(items.last['iosSelectedSystemImage'], 'phone.fill');
    expect(items.last['iconPng'], isNull);
    expect(items.first['iconPng'], isA<Uint8List>());
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('disposing while icons load does not send late native updates',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: LiquidGlassNavBar(currentIndex: 0, onTap: (_) {}, items: [
      LiquidGlassNavItem(icon: Image.memory(_redPng), label: 'Inbox'),
      const LiquidGlassNavItem(icon: Icon(Icons.call), label: 'Calls'),
    ])));
    await tester.pumpWidget(const SizedBox());
    final updatesAfterDisposal =
        nativeCalls.where((call) => call.method == 'update').length;
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
    expect(nativeCalls.where((call) => call.method == 'update').length,
        updatesAfterDisposal);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
