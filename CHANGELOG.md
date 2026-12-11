## 3.0.1

- Fix clipped native dropdown shadows on iOS and macOS by expanding the glass host around the menu while preserving the menu's layout and hit area. Add `LiquidGlassBackdropGroup.nativeEffectPadding` for floating native groups that need room for glass effects.

## 3.0.0

- **Breaking:** Migrate Material widgets and public style types to `package:material_ui/material_ui.dart`, including dropdown `itemStyle` and text-field `InputDecoration`. This fixes type conflicts in apps using the standalone Material library and keeps themes and localizations consistent. Requires Flutter 3.47+ and Dart 3.13+; consumers must use `material_ui` types for Material-specific parameters.

## 2.4.0

- Add `LiquidGlassDropdown<T>` and `LiquidGlassDropdownItem<T>` with a fully customizable trigger, native Apple glass menus, and the package's Flutter fallback elsewhere. Support controlled selection, disabled entries, icons, keyboard navigation, dismissal, constrained scrolling, and configurable menu styling and placement.

## 2.3.4

- Keep UIKit selection animations on iOS when `fade` is configured. On Flutter bars, shrink the highlight as it fades out on tap, and keep it opaque with a slight lift while sliding.

## 2.3.3

- Preserve the full native iOS navigation rim, shadow, and selection motion by allocating transparent effect space around the platform view instead of clipping at the tab bar's content edge. Keep the bar's layout size and position unchanged, and keep effects covered by Flutter overlays.
- Align iOS 26+ `UITabBar` floating platter margins with Flutter's allocated bounds so main and split navigation pills preserve full inner padding, and match interface style brightness to bar foreground colors.
- Restore native iOS tab-bar tapping and continuous horizontal sliding by keeping the inactive Duo host behind and hit-test transparent in horizontal layouts, eagerly claiming touches inside the bar bounds, and avoiding destructive `UITabBar.items` replacements during selection updates.
- Restore unclipped native Duo tab-bar effects inside its full-window host. Keep the extra effect area non-interactive.

## 2.3.2

- Clip native iOS navigation effects to their platform-view bounds so glass rims and shadows do not leak through Flutter drawers, bottom sheets, dialogs, or overlays. Apply the same containment to native Duo navigation.

# 2.3.1

- Fix the bugs with tapping on item except selected one.

## 2.3.0

- Keep ordinary phone navigation at the bottom and restore native iPhone Duo placement on the status-bar side for vertical controls, including pose changes and Split View. Preserve bottom highlight animation in horizontal layouts.
- Let desktop apps explicitly select bottom or sidebar layout and choose the sidebar edge with `LiquidGlassNavBarSide`; reserve content space without automatic placement changes.
- Add `animationStyle`, `animationDuration`, and the `fade` highlight animation: fade out the previous selection, then fade in the new one, including sidebars and split surfaces.
- Make Flutter highlight transitions quicker, preserve continuity during rapid taps, and honor Reduce Motion. Keep `androidAnimationStyle` supported.
- Use the native iOS bottom bar by default; choosing fade uses Flutter destinations over native glass. Update the example and navigation documentation.
- - Fix native iOS navigation showing circle placeholders when destinations only provide Flutter icons or images. Render `icon` and `activeIcon` into native images for bottom bars and Duo navigation, preserving image colors and explicit SF Symbol overrides.
- Refresh native destinations when images finish loading or icon widgets, colors, labels, and badges change; dispose offscreen rendering resources with the navigation bar.

## 2.2.1

- Fix the non working onTap in some specific cases. 

## 2.2.0

- Add `separateLastItem` and `splitGap` for a separate final destination surface, preserving global selection across bottom bars and sidebars; use UIKit's prominent-tab presentation in adaptive iOS navigation on iOS 27+.
- Add `LiquidGlassAdaptiveNavigation` with a standard UIKit Liquid Glass tab-bar controller on iOS, letting the system manage Duo placement, shape, and content insets.
- Add `LiquidGlassNavBarAttachment.floating` and `.attached` for inset or edge-attached Flutter navigation, with a desktop demo switch.
- Correct desktop sidebar corners and inset selection shapes, clip the surface outline, and remove navigation drop shadows.
- Adapt Flutter navigation to available side margins and compact windows while preserving page state and controlled selection.

## 2.1.0

- Add `LiquidGlassNavBarLayout.sidebar` for vertical desktop navigation alongside the existing mobile-style bottom layout, with native macOS glass and the Windows Flutter renderer.
- Add configurable sidebar width, scrollable destinations, selected icons, badges, tooltips, and keyboard-accessible navigation in both layouts.
- Make `LiquidGlassFloatingNavBar` position sidebars at the directional start with safe-area-aware top, bottom, and side spacing.
- Adapt the example app to use a sidebar in wide macOS and Windows windows and a bottom bar in compact windows.

## 2.0.1

- Add `LiquidGlassRouteObserver` to switch covered native glass backgrounds to Flutter while sheets, dialogs, or pages are visible and restore native glass after their exit transitions.
- Add `nativeGlassEnabled` to `LiquidGlassCard` and `PlatformGlass` so apps can switch rendering without remounting the child.
- Honor `borderOpacity` and `borderWidth` for custom iOS strokes in legacy material and Reduce Transparency mode.

## 2.0.0

- Add native macOS Liquid Glass through AppKit platform views and SwiftUI, with native system material on macOS versions before 26.
- Add a shared page-level macOS `GlassEffectContainer` host to avoid one `NSHostingController` per surface.
- Add CocoaPods and Swift Package Manager support for the macOS plugin.
- Add Windows support through a lightweight Dart-only plugin registration and the optimized Flutter glass renderer.
- Enable shared navigation-bar scroll resizing on macOS and Windows.
- Enable Swift Package Manager explicitly in the example app so iOS and macOS native plugins resolve without global Flutter configuration.

## 1.5.0

- Add a page-level native iOS glass host through `LiquidGlassBackdropGroup`, using one `UiKitView`, one `UIHostingController`, and one SwiftUI `GlassEffectContainer` for multiple surfaces.
- Batch visible surface geometry and appearance updates during scrolling while omitting off-screen surfaces.
- Add configurable native iOS system and clear glass styles.
- Preserve standalone native surface rendering outside a backdrop group.

## 1.4.1

- Add shared Backdrop Filters that fixes Android rendering differences between the first visible grouped surface and its siblings while scrolling.

## 1.4.0

- Add exact solid-color Android rendering with no blur, gradient, border, or shadow.
- Add `androidColor` shortcuts to cards and buttons.
- Support page-level solid Android styles through existing settings scopes and backdrop groups, while preserving per-component overrides.

## 1.3.1

- Make `LiquidGlassNavItem.icon` and `activeIcon` Widget-only and remove Material code-point and Android-specific icon fields.

## 1.3.0

- Stretch the Android navigation indicator vertically in response to horizontal drag speed, with a short decay when movement pauses.
- Add `liquid`, `elastic`, `pulse`, and `smooth` Android navigation animation styles.
- Add `LiquidGlassNavBarAnimationResolver` and `LiquidGlassNavBarAnimationState` for custom indicator geometry.

## 1.2.1

- Clamp native iOS colour components and render iOS 26 surfaces with `glassEffect` directly to reduce drawable pressure.
- Add a configurable upward-scroll threshold before the navigation bar expands.
- Improve Android scrolling performance by lowering the default blur cap, pausing blur and shadows without remounting descendants, and delaying effect restoration until scrolling settles.
- Add `LiquidGlassTextField`, keeping Flutter text editing over the platform-adaptive glass surface.

## 1.2.0

- Make `LiquidGlassNavBar` a normal layout widget and add `LiquidGlassFloatingNavBar` for safe-area-aware floating placement.
- Unify iOS and Android scroll resizing under `LiquidGlassNavBarScrollConfiguration`, retaining deprecated platform-specific type aliases.
- Preserve all four corner radii in native iOS surfaces.
- Render iOS 26 surfaces inside `GlassEffectContainer` and adapt native/fallback rendering for Reduce Transparency and Increase Contrast.
- Respect Reduce Motion in native iOS glass and navigation animations.

## 1.1.0

- Add configurable Android nav-bar collapse on downward scrolling, with upward-scroll and five-second idle expansion.
- Reduce the native iOS nav bar's default bottom spacing while keeping Android spacing unchanged.

## 1.0.6

- Add configurable native iOS nav-bar collapse on downward scrolling, with upward-scroll and five-second idle expansion.
- Expand README guidance and document all public constructors and parameters.

## 1.0.5

- Preserve custom Android tint colors through the glass highlight gradient instead of washing them out with white.
- Make `LiquidGlassSettings.matteDark` render a clearly dark matte surface and inherit correctly through performance-only backdrop groups.
- Add shared baseline settings through `LiquidGlassBackdropGroup`, with per-component overrides.
- Improve Android scrolling performance by pausing grouped backdrop blur during motion, retaining stable backdrop keys, and isolating nav drag repaints.

## 1.0.4

- Improve the Android navigation indicator with finger-following drag selection, active item previews, press expansion, and an iOS-style vertical stretch during tab jumps.
- Add Android widget icons for `LiquidGlassNavItem`.
- Scope example backdrop groups per page to keep Android glass colors stable during horizontal navigation.

## 1.0.3

- Add `LiquidGlassScrollBehavior` to keep Android glass colors stable during overscroll.

## 1.0.2

- Added pages for example app.
- Improve animation for android navigation bar.
- Improve native iOS usage.

## 1.0.1

- Prepare the package for a `1.0.1` patch release.
- Format the example search item list.

## 1.0.0

- Initial release as `flutter_liquid_glass_kit`.
- Add Swift Package Manager support for iOS plugin consumers.
- Render Liquid Glass natively on iOS with SwiftUI glass surfaces.
- Add native iOS floating tab bar support.
- Add optimized Flutter matte-glass fallback for Android and other platforms.
- Add reusable glass card, button, and navigation bar widgets.
- Add runnable example app.
