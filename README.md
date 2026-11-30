# flutter_liquid_glass_kit

Platform-adaptive Liquid Glass components for Flutter. The package uses native
SwiftUI glass on iOS and macOS, with an optimized Flutter renderer elsewhere.

| Platform | Renderer |
|---|---|
| iOS 26+ | Native SwiftUI `.glassEffect()` |
| iOS 16-25 | Native system-material fallback |
| Android | Optimized Flutter blur, tint, highlight, border, and shadow |
| macOS 26+ | Native SwiftUI `.glassEffect()` |
| macOS 12-15 | Native SwiftUI system-material fallback |
| Windows | Flutter desktop blur, tint, highlight, border, and shadow |
| Web | Flutter blur, tint, highlight, border, and shadow |

macOS uses a native AppKit/SwiftUI plugin with CocoaPods and Swift Package
Manager support. Windows remains a Dart-only plugin implementation and needs no
native plugin binary or extra platform setup.

## Installation

```bash
flutter pub add flutter_liquid_glass_kit
```

```dart
import 'package:flutter_liquid_glass_kit/flutter_liquid_glass_kit.dart';
```

## Components

### Card

```dart
const LiquidGlassCard(
  padding: EdgeInsets.all(20),
  child: Text('Hello, Glass!'),
)
```

`width` and `height` are optional fixed dimensions. When they are omitted, the
card follows its parent constraints and child size. `margin` is outside the
glass surface; `padding` is inside it.

### Button

```dart
LiquidGlassButton(
  onPressed: () {},
  isLoading: false,
  child: const Text('Continue'),
)
```

A null `onPressed` disables the button. `isLoading: true` also disables taps and
replaces the child with a progress indicator. Use `pressScaleFactor` and
`animationDuration` to customize press feedback.

### Text field

```dart
LiquidGlassTextField(
  controller: nameController,
  decoration: const InputDecoration(
    hintText: 'Name',
    prefixIcon: Icon(Icons.person_outline),
  ),
  textInputAction: TextInputAction.next,
  autofillHints: const [AutofillHints.name],
  onSubmitted: saveName,
)
```

The editable field remains a Flutter `TextField`, while its background uses
native SwiftUI glass on Apple platforms and the optimized fallback elsewhere.
This keeps Flutter controllers, focus nodes, formatters, selection, autofill,
and keyboard behavior available without a second native text-input bridge.
Provide borders through `decoration` when needed; otherwise the glass outline
is used.

### Navigation bar

`LiquidGlassNavBar` is a normal layout widget. It is controlled: update
`currentIndex` from `onTap`.

```dart
Scaffold(
  body: pages[currentIndex],
  bottomNavigationBar: SafeArea(
    minimum: const EdgeInsets.all(16),
    child: LiquidGlassNavBar(
      currentIndex: currentIndex,
      onTap: (index) => setState(() => currentIndex = index),
      items: const [
        LiquidGlassNavItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Home',
          iosSystemImage: 'house',
          iosSelectedSystemImage: 'house.fill',
        ),
        LiquidGlassNavItem(
          icon: Text('S'),
          label: 'Search',
          iosSystemImage: 'magnifyingglass',
        ),
      ],
    ),
  ),
)
```

Use `LiquidGlassFloatingNavBar` inside a `Stack` when content should continue
behind the bar:

```dart
Stack(
  children: [
    pages[currentIndex],
    LiquidGlassFloatingNavBar(
      child: LiquidGlassNavBar(
        currentIndex: currentIndex,
        onTap: (index) => setState(() => currentIndex = index),
        items: items,
      ),
    ),
  ],
)
```

The floating wrapper applies horizontal padding and includes the bottom safe
area by default. Set `respectSafeArea: false` only when an ancestor already
handles it.

#### Desktop sidebar and bottom layouts

On Windows and macOS, use `layout: LiquidGlassNavBarLayout.sidebar` for a
vertical sidebar, or keep `LiquidGlassNavBarLayout.bottom` (the default) for
the same horizontal dock used on mobile. Both use native glass on macOS and
the Flutter glass renderer on Windows.

```dart
Row(
  children: [
    SafeArea(
      minimum: const EdgeInsets.all(16),
      child: LiquidGlassNavBar(
        layout: LiquidGlassNavBarLayout.sidebar,
        sidebarWidth: 240,
        currentIndex: currentIndex,
        onTap: (index) => setState(() => currentIndex = index),
        items: items,
      ),
    ),
    Expanded(child: pages[currentIndex]),
  ],
)
```

Sidebar labels appear beside icons. Set `showLabels: false` and
`sidebarWidth: 72` for an icon-only rail with tooltips. Destinations support
mouse clicks, keyboard focus and activation, active icons, and badges. The
sidebar follows its parent's height constraints and scrolls in short windows;
give the `Row` a bounded height to keep navigation within the window.

`LiquidGlassFloatingNavBar` also accepts a sidebar child. It positions it at
the directional start (left in LTR, right in RTL), using `horizontalPadding`,
`topPadding`, and `bottomPadding` plus safe-area insets. Reserve space for it
in the page content if overlap is unwanted. `iosBottomPadding` only applies
to bottom layout.

Choose the layout with a `LayoutBuilder` in your app shell based on available
window width, or use `LiquidGlassAdaptiveNavigation` to use free content margins
automatically. Apps can also retain either explicit layout at any width.
`height`, scroll-driven resizing, and dock indicator animation settings only
apply to bottom layout.

#### Native iPhone navigation and adaptive desktop layouts

`LiquidGlassAdaptiveNavigation` uses a standard UIKit tab-bar controller on
iOS. UIKit manages the Liquid Glass shape, selection indicator, safe-area
insets, and placement beneath the status bar when tabs become vertical on Duo.
It follows the system as the device folds, rotates, or enters Split View.
Provide `iosSystemImage` and `iosSelectedSystemImage` for each destination.
Flutter page state and controlled selection remain in your app.

```dart
Scaffold(
  body: LiquidGlassAdaptiveNavigation(
    contentMaxWidth: 560,
    navigationBar: LiquidGlassNavBar(
      attachment: LiquidGlassNavBarAttachment.attached,
      currentIndex: currentIndex,
      onTap: (index) => setState(() => currentIndex = index),
      items: items,
    ),
    body: pages[currentIndex],
  ),
)
```

On desktop and other Flutter renderers, `attachment` supports `floating`
(default) and `attached`. Floating sidebars have 20-point outer corners with
matching inset selection corners. Attached navigation sits flush against the
window edge with square outer corners. Desktop navigation omits drop shadows;
other glass components retain their own shadow settings. Attached panels use
the Flutter glass surface to keep their edges square, including on macOS;
floating macOS sidebars retain native glass. An explicit
`borderRadius` overrides the default surface shape. UIKit controls the native
iOS presentation, so these Flutter shape and attachment settings do not
replace the system tab-bar design.

The Flutter layout measures margins beside width-constrained content and uses
the larger free margin for a sidebar, breaking ties at the directional start.
If neither side fits `sidebarWidth` plus `gap`, it uses a bottom bar. Configure
`contentMaxWidth`, `contentAlignment`, `margin`, and `gap` for your app shell;
`sidebarShowLabels` affects Flutter sidebars only. The demo includes a
Floating/Attached desktop switch.

This follows Apple's [Designing for iPhone Duo](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo)
guidance to use standard system navigation and preserve its default placement.

#### Separate the final destination

Set `separateLastItem: true` to give the last item, such as Profile, its own
glass surface while keeping one `currentIndex` and `onTap` callback:

```dart
LiquidGlassNavBar(
  separateLastItem: true,
  splitGap: 12,
  currentIndex: currentIndex,
  onTap: onTap,
  items: items,
)
```

Flutter bottom layouts place it at the directional end; sidebars place it below
the primary group. Both floating and attached presentations support splitting.
Selection, badges, active icons and inherited settings apply to both surfaces.
`splitGap` controls Flutter spacing. Adaptive iOS navigation uses the system's
prominent-tab presentation on iOS 27 and later; older iOS versions retain their
standard grouped tabs. UIKit chooses the native spacing and adapts the split
to the available layout. The demo separates Profile and includes a desktop
“Separate last” toggle.

On the Flutter fallback, users can hold and drag the selection indicator. Icons
and labels preview the item under the indicator, but navigation occurs only
after release. Cancelling restores the current item. During horizontal dragging,
the indicator stretches vertically in proportion to finger speed and relaxes
when movement pauses.

Choose a built-in Android indicator animation:

```dart
LiquidGlassNavBar(
  currentIndex: currentIndex,
  onTap: onTap,
  androidAnimationStyle: LiquidGlassNavBarAnimationStyle.elastic,
  items: items,
)
```

Available styles are `liquid`, `elastic`, `pulse`, and `smooth`. These fallback
dock animations also apply on macOS and Windows. The value can be changed at
runtime like any other widget property. For complete control, provide a
geometry resolver:

```dart
LiquidGlassNavBar(
  currentIndex: currentIndex,
  onTap: onTap,
  androidAnimationResolver: (state) {
    final speed = (state.dragSpeed / 1800).clamp(0.0, 1.0);
    return Rect.fromCenter(
      center: Offset(state.center, state.dockHeight / 2),
      width: state.restingRect.width + 12 * state.holdProgress,
      height: state.restingRect.height + 24 * speed,
    );
  },
  items: items,
)
```

The resolver receives transition progress, hold progress, signed drag velocity,
item dimensions, travel distance, and resting geometry. Keep it fast and free
of side effects because it runs every animation frame. These options affect the
Flutter fallback indicator used by Android, macOS, Windows, and web; native iOS
continues using its system animation.

iOS, Android, macOS, and Windows can optionally shrink the bar while a vertical
scrollable moves down, then restore it after enough upward movement or an idle
delay. One configuration applies across these platforms:

```dart
LiquidGlassNavBar(
  currentIndex: currentIndex,
  onTap: onTap,
  scrollConfiguration: const LiquidGlassNavBarScrollConfiguration(
    collapsedScale: 0.82,
    collapseThreshold: 12,
    expandThreshold: 12,
    animationDuration: Duration(milliseconds: 280),
    idleExpandDuration: Duration(seconds: 5),
  ),
  items: items,
)
```

Use `iosScrollConfiguration` or `androidScrollConfiguration` only when one
platform needs different values. macOS and Windows use the shared
`scrollConfiguration`. The former
`LiquidGlassIOSNavBarScrollConfiguration` and
`LiquidGlassAndroidNavBarScrollConfiguration` names remain as deprecated type
aliases.

The behavior also expands at the top and when an item is selected. It listens
through the nearest `ScrollNotificationObserver`; a `Scaffold` supplies one
automatically. Wrap custom layouts in `ScrollNotificationObserver` when no
`Scaffold` ancestor is present. Platform overrides are ignored outside their
target platform. Scroll resizing is disabled on web.

`icon` and `activeIcon` accept arbitrary widgets and inherit the active
`IconTheme` and `DefaultTextStyle`. Do not set an explicit colour when the
widget should follow selected/unselected styling. Native iOS uses SF Symbol
names from `iosSystemImage` and `iosSelectedSystemImage`; when omitted, it uses
the neutral `circle` symbol.

## Native Apple fidelity

Native surfaces preserve all four Flutter corner radii. On iOS 26 and macOS 26
each surface uses SwiftUI `glassEffect` directly; Reduce Transparency replaces
blur with a strong opaque tint, Increase Contrast strengthens tint and borders,
and Reduce Motion disables interactive glass. Earlier supported Apple systems
use the same per-corner shape and accessibility adaptations with system
material.

Wrap a page's surfaces in `LiquidGlassBackdropGroup` to use one native
platform view and one SwiftUI hosting controller for the page: `UiKitView` on
iOS or `AppKitView` on macOS. Descendant cards, buttons, text fields, and direct
`PlatformGlass` widgets register their current geometry and style with that
host. On Apple OS 26+, the host renders them together inside one SwiftUI
`GlassEffectContainer`; off-screen surfaces are omitted from native updates.

```dart
LiquidGlassBackdropGroup(
  child: ListView(
    padding: const EdgeInsets.all(16),
    children: const [
      LiquidGlassCard(child: Text('Account')),
      SizedBox(height: 12),
      LiquidGlassCard(child: Text('Privacy')),
    ],
  ),
)
```

Use one group per visible page. Do not place a single group around multiple
`PageView` pages or overlapping route transitions. A `PlatformGlass` outside a
group remains supported and creates its own native view for compatibility.
Cards are passive glass; buttons and enabled text fields opt into native
interactive response.

## Shared settings

Define a baseline once with `LiquidGlassSettingsScope`:

```dart
LiquidGlassSettingsScope(
  settings: LiquidGlassSettings.matteDark.copyWith(
    tintColor: const Color(0xFF9333EA),
    tintOpacity: 0.30,
  ),
  child: const MyAppContent(),
)
```

Or define settings while grouping non-overlapping fallback surfaces:

```dart
LiquidGlassBackdropGroup(
  settings: const LiquidGlassSettings.matteDark,
  child: ListView(children: glassCards),
)
```

Page-specific settings use the same boundary. Every descendant component
inherits the page color unless it supplies local settings:

```dart
LiquidGlassBackdropGroup(
  settings: const LiquidGlassSettings(
    androidColor: Color(0xFF355C68),
  ),
  child: const SavedPage(),
)
```

Settings resolve in this order:

1. Settings passed directly to a card, button, nav bar, or `PlatformGlass`.
2. The nearest `LiquidGlassSettingsScope` or configured backdrop group.
3. `LiquidGlassSettings.matteLight`.

A component can override the shared baseline:

```dart
const LiquidGlassCard(
  settings: LiquidGlassSettings(
    tintColor: Color(0xFF16A34A),
    tintOpacity: 0.32,
  ),
  child: Text('Local green tint'),
)
```

## Settings reference

| Parameter | Default | Behavior |
|---|---:|---|
| `tintColor` | `null` | Custom surface color. Null selects an adaptive matte tint on the fallback. |
| `androidColor` | `null` | Exact solid Android color. When set, skips blur, gradient, border, and shadow. Ignored on other platforms. |
| `iosGlassStyle` | `LiquidGlassIOSStyle.system` | Native Apple custom-surface style. `system` follows the user's Clear/Opaque preference; `clear` always requests clear glass. Native iOS navigation remains system-managed. |
| `tintOpacity` | `0.15` | Tint strength from `0.0` to `1.0`. Saturated colors usually work well at `0.20-0.40`. |
| `blurSigma` | `20` | Requested backdrop blur. Forwarded to native Apple surfaces and capped on Flutter fallback platforms. |
| `androidBlurSigma` | `8` | Maximum fallback blur. Named for compatibility; set to `0` for a fast matte-only surface. |
| `borderOpacity` | `0.25` | Fallback border-highlight opacity. |
| `borderWidth` | `1` | Fallback border width in logical pixels. |
| `shadowOpacity` | `0.12` | Fallback drop-shadow opacity. Set to `0` on dense screens to reduce paint cost. |
| `shadowBlurRadius` | `16` | Fallback shadow blur radius. |
| `shadowOffset` | `(0, 4)` | Fallback shadow offset. |

Built-in presets:

- `LiquidGlassSettings.matteLight`: bright neutral glass.
- `LiquidGlassSettings.matteDark`: strong charcoal glass with a lower Android
  blur cap.

For a visible custom tint, provide both color and opacity:

```dart
const LiquidGlassSettings(
  tintColor: Color(0xFF9333EA),
  tintOpacity: 0.30,
)
```

To follow the user's Apple Liquid Glass appearance preference, keep the default
system style. Force clear glass only when the design explicitly requires it:

```dart
const LiquidGlassCard(
  settings: LiquidGlassSettings(
    iosGlassStyle: LiquidGlassIOSStyle.system,
  ),
  child: Text('Follows Clear or Opaque'),
)

const LiquidGlassCard(
  settings: LiquidGlassSettings(
    iosGlassStyle: LiquidGlassIOSStyle.clear,
  ),
  child: Text('Always clear'),
)
```

## Android performance

For maximum performance, provide `androidColor`. Android then paints one solid
color and skips all glass effects. Cards and buttons also expose this as a
direct per-component shortcut:

```dart
LiquidGlassBackdropGroup(
  settings: const LiquidGlassSettings(
    androidColor: Color(0xFF263238),
  ),
  child: ListView(
    children: const [
      LiquidGlassCard(child: Text('Inherited page color')),
      LiquidGlassCard(
        androidColor: Color(0xFF00695C),
        child: Text('Card override'),
      ),
      LiquidGlassButton(
        androidColor: Color(0xFF3949AB),
        onPressed: null,
        child: Text('Button override'),
      ),
    ],
  ),
)
```

On iOS and macOS these components continue using native glass. To opt one Android
component back into glass inside a solid page scope, pass local settings with
`androidColor` omitted.

Wrap scrollable sections containing several glass surfaces in
`LiquidGlassBackdropGroup`. It coordinates inherited settings and, by default,
pauses blur and blurred shadows while scrolling while preserving tint, border,
and content. Backdrop filters remain independent for consistent Android color:

```dart
LiquidGlassBackdropGroup(
  shareBackdropFilters: false,
  disableBlurWhileScrolling: true,
  disableShadowsWhileScrolling: true,
  effectRestoreDelay: Duration(milliseconds: 80),
  child: ListView.builder(
    itemCount: items.length,
    itemBuilder: (context, index) => LiquidGlassCard(
      child: ItemRow(items[index]),
    ),
  ),
)
```

The short restore delay prevents expensive effects from being recreated
between closely spaced scroll notifications. Set either disable flag to
`false` to keep that effect active during motion, or set `effectRestoreDelay`
to `Duration.zero` for immediate restoration. Other useful optimizations:

- Set `shareBackdropFilters: true` only for non-overlapping surfaces after
  checking target Android devices. It reduces blur passes, but grouped filters
  can render the first visible surface with different brightness on some
  Android renderers while scroll clipping changes.

- Lower `androidBlurSigma` to `6-8`, or `0` for matte-only rendering.
- Reduce `shadowBlurRadius` or set `shadowOpacity` to `0` in long lists.
- Use lazy lists such as `ListView.builder`.
- Avoid continuously animated backgrounds behind large blurred surfaces.
- Use `LiquidGlassScrollBehavior` to remove Android overscroll effects that can
  alter backdrop sampling.

Do not put overlapping `PageView` pages, route transitions, or floating surfaces
in one backdrop group. Grouped filters share input and overlapping surfaces can
sample the wrong backdrop. `LiquidGlassNavBar` already disables shared backdrop
filtering for its floating fallback surface.

## Rendering mode

```dart
if (isNativeLiquidGlassSupported) {
  print('Native Apple surface');
} else {
  print('Flutter fallback surface');
}
```

This value is true on iOS and macOS even before OS 26 because supported older
systems still use a native material fallback. Android, Windows, web, and other
platforms return false.

## Requirements

- Flutter 3.19 or newer
- Dart 3.0 or newer
- iOS 16+; iOS 26+ uses native Liquid Glass
- macOS 12+; macOS 26+ uses native Liquid Glass
- Android API 21+
- Windows desktop targets supported by Flutter 3.19+

### Native glass under sheets and dialogs

Register a `LiquidGlassRouteObserver()` in `MaterialApp.navigatorObservers`
(or `Navigator.observers`). Use a separate instance for each nested navigator
whose routes can cover glass. The observer switches covered glass backgrounds
to the Flutter renderer until the covering routes finish leaving. It also
handles a root dialog covering a nested navigator. Place each
`LiquidGlassBackdropGroup` inside the route that owns its surfaces.

For overlays managed outside a navigator, set
`LiquidGlassCard(nativeGlassEnabled: false, child: ...)` while the overlay is
visible, and restore it when the overlay finishes dismissing. `PlatformGlass`
also accepts this flag. The Flutter child stays mounted during the switch.

On iOS, `borderOpacity` and `borderWidth` control the package's strokes in
legacy material and Reduce Transparency mode. SwiftUI draws the rim of its
system glass effect.

To compare with and without the workaround on iOS, run
`flutter run --release -t lib/glass_overlay_repro.dart` from `example`. Try
opening and dragging the opaque sheet, dismissing it, and opening a dialog
above it. The switch at the top enables or disables the observer.
