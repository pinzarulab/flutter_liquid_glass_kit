/// Platform-adaptive Liquid Glass components for Flutter.
///
/// The package renders native SwiftUI glass on iOS and macOS, with an optimized
/// Flutter matte-glass fallback on Android, Windows, web, and other platforms. Start with
/// [LiquidGlassCard], [LiquidGlassButton], [LiquidGlassDropdown],
/// [LiquidGlassTextField], or [LiquidGlassNavBar].
/// Use [LiquidGlassFloatingNavBar] when navigation should
/// float above content, or [LiquidGlassAdaptiveNavigation] for native Duo
/// placement, bottom phone tabs, and explicitly placed desktop navigation. Use
/// [LiquidGlassSettingsScope] for an app-wide baseline and
/// [LiquidGlassBackdropGroup] around each page of non-overlapping glass
/// surfaces. This shares one native host on Apple platforms and can coordinate backdrop
/// work on fallback platforms. Set [LiquidGlassSettings.androidColor] for a
/// low-cost solid Android surface with no glass effects.
library flutter_liquid_glass_kit;

export 'src/desktop_plugin.dart';
export 'src/liquid_glass_card.dart';
export 'src/liquid_glass_button.dart';
export 'src/liquid_glass_dropdown.dart';
export 'src/liquid_glass_nav_bar.dart';
export 'src/liquid_glass_settings.dart';
export 'src/liquid_glass_route_observer.dart' show LiquidGlassRouteObserver;
export 'src/liquid_glass_text_field.dart';
export 'src/platform_glass.dart';
export 'src/fallback_glass.dart'
    show LiquidGlassBackdropGroup, LiquidGlassScrollBehavior;
