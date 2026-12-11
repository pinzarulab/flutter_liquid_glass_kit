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
import 'package:material_ui/material_ui.dart';
import 'package:flutter_liquid_glass_kit/flutter_liquid_glass_kit.dart';
```

Use `package:material_ui/material_ui.dart` for Material widgets, themes,
`ButtonStyle`, and `InputDecoration`. This package uses those standalone types;
the legacy types from `package:flutter/material.dart` are distinct and cannot
be passed to its Material-specific parameters.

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

### Dropdown menu

`LiquidGlassDropdown<T>` gives you a fully custom trigger and a glass menu.
The trigger can be a regular Flutter button, an icon, `LiquidGlassButton`, or
any custom interactive widget. Only the menu receives glass styling: native
SwiftUI glass on iOS and macOS, native system material on older Apple OS
versions, and the package's Flutter fallback on other platforms.

```dart
// Inside a State object, with: String sortOrder = 'recent';
LiquidGlassDropdown<String>(
  value: sortOrder,
  onSelected: (value) => setState(() => sortOrder = value),
  buttonBuilder: (context, onPressed, isOpen) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: Icon(isOpen ? Icons.expand_less : Icons.expand_more),
    label: Text('Sort: $sortOrder'),
  ),
  items: const [
    LiquidGlassDropdownItem(
      value: 'recent',
      leading: Icon(Icons.schedule),
      child: Text('Most recent'),
    ),
    LiquidGlassDropdownItem(
      value: 'name',
      leading: Icon(Icons.sort_by_alpha),
      child: Text('Name'),
    ),
    LiquidGlassDropdownItem(
      value: 'archived',
      enabled: false,
      child: Text('Archived'),
    ),
  ],
)
```

Connect the builder's `onPressed` to your trigger. It becomes null when
`enabled: false`, the list is empty, or all items are disabled. `isOpen` lets
you customize the trigger's open state. For keyboard focus restoration, pass
the same caller-owned `FocusNode` to `buttonFocusNode` and your trigger button.

Use `settings`, `androidColor`, `borderRadius`, and `menuPadding` to customize
the menu surface, and `itemStyle` for entry text, spacing, hover, and focus
styles. Items accept arbitrary `child`, `leading`, and `trailing` widgets;
the selected value displays a checkmark unless a trailing widget is supplied.
Selection is controlled through `value` and `onSelected`; omit `value` for
an action menu without a selected entry.

`menuWidth` defaults to 240 and `menuMaxHeight` to 320 logical pixels. Long
menus scroll inside the glass surface. Placement adjusts to screen edges,
safe-area insets, and the keyboard. Customize the anchor with `alignment`
(directional bottom-start by default) and `offset` (eight pixels below).
Outside taps dismiss the menu and are consumed; Escape, route back, and
pressing the trigger again also dismiss it. `onOpened` and `onClosed` report
menu visibility changes. The floating menu has its own glass host and
independent fallback blur so it can overlap other glass surfaces.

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

Phone navigation stays at the bottom, with native adaptive placement on iPhone
Duo: when the system uses vertical controls, tabs sit on the status-bar side.
UIKit chooses the correct edge across device poses and Split View; inner-display
portrait retains horizontal navigation. This follows Apple’s
[designing for iPhone Duo guidance](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo).
Use `LiquidGlassAdaptiveNavigation` for this native integration.

On desktop, developers select the layout explicitly; window width
does not change it. Your app can use `LayoutBuilder` to supply different desktop
parameters at its own breakpoints.

#### Content and desktop placement

`LiquidGlassAdaptiveNavigation` reserves space for the requested navigation and
preserves page state during resizing. Set `navigationBar.layout` to `bottom` or
`sidebar` on desktop, and use `sidebarSide` for `start`, `end`, `left`, or `right`.
Directional edges follow the app's reading direction.

```dart
Scaffold(
  body: LiquidGlassAdaptiveNavigation(
    contentMaxWidth: 560,
    sidebarSide: LiquidGlassNavBarSide.right,
    navigationBar: LiquidGlassNavBar(
      layout: LiquidGlassNavBarLayout.sidebar, // Desktop; Duo follows UIKit.
      attachment: LiquidGlassNavBarAttachment.attached,
      currentIndex: currentIndex,
      onTap: (index) => setState(() => currentIndex = index),
      items: items,
    ),
    body: pages[currentIndex],
  ),
)
```

`contentMaxWidth`, `contentAlignment`, `margin`, and `gap` configure the content
area. `sidebarShowLabels` affects desktop sidebars only. Content uses the space
remaining beside an explicit sidebar, even in a narrow desktop window.

`attachment` supports `floating` (default) and `attached` on Flutter renderers.
Floating sidebars have 20-point outer corners and matching inset selection
corners. Attached navigation sits flush against the window edge with square
outer corners. Desktop navigation omits drop shadows. Attached macOS panels use
Flutter glass for square edges; floating macOS sidebars retain native glass.
An explicit `borderRadius` overrides the default surface shape. The native iOS
bottom bar retains UIKit's shape and selection behavior by default. Duo vertical
navigation uses the system tab bar, including its shape, animation, spacing,
and prominent final tab where supported. Desktop layout and side parameters
do not override Duo’s system placement.

Native iOS uses `icon` and `activeIcon` automatically when `iosSystemImage` is
omitted. `Image.asset`, `Image.memory`, and custom Flutter icon widgets work
in both native bottom tabs and Duo navigation. Images are fitted into a
25-point icon area and keep their colors; `Icon` and text widgets inherit
active/inactive colors. Optional `iosSystemImage` and
`iosSelectedSystemImage` names take precedence when you want SF Symbols.

```dart
LiquidGlassNavItem(
  icon: Image.asset('assets/icons/inbox.png', width: 24, height: 24),
  activeIcon: Image.asset('assets/icons/inbox_selected.png', width: 24, height: 24),
  label: 'Inbox',
)
```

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
`splitGap` controls spacing between the surfaces, including native iOS bottom
bars. Duo’s native vertical bar uses the system’s prominent-tab treatment on
supported iOS versions. The demo separates Profile and includes a desktop “Separate last” toggle.

On the Flutter fallback, users can hold and drag the selection indicator. Icons
and labels preview the item under the indicator, but navigation occurs only
after release. Cancelling restores the current item. During horizontal dragging,
the indicator stretches vertically in proportion to finger speed and relaxes
when movement pauses.

Choose a highlight animation:

```dart
LiquidGlassNavBar(
  currentIndex: currentIndex,
  onTap: onTap,
  animationStyle: LiquidGlassNavBarAnimationStyle.fade,
  animationDuration: const Duration(milliseconds: 360),
  items: items,
)
```

Available dock styles are `liquid`, `elastic`, `pulse`, `smooth`, and `fade`.
`fade` shrinks and fades out the old highlight on selection, then grows and
fades in the new one. When you drag the Flutter dock highlight, it grows
slightly, stays fully visible, and returns to its resting size as it settles.
The tap transition also works with desktop sidebars and split navigation.

`animationDuration` defaults to 360 ms. Interrupted taps continue from the current
highlight position and opacity, and Reduce Motion makes selection immediate.
The new `animationStyle` parameter overrides the existing `androidAnimationStyle`
parameter, which remains supported.

On iOS, bottom tabs and Duo navigation use the native UIKit selection animation
and timing regardless of `animationStyle`.
The other preset styles animate the Flutter bottom dock; sidebars retain their
standard selection treatment. For custom dock geometry, provide a resolver
(which takes precedence over the preset animation):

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
widget should follow selected/unselected styling. Native iOS uses explicit SF Symbol
names from `iosSystemImage` and `iosSelectedSystemImage` when provided. Otherwise,
it renders `icon` and `activeIcon` as native images, preserving image colors.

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

- Flutter 3.47 or newer
- Dart 3.13 or newer
- iOS 16+; iOS 26+ uses native Liquid Glass
- macOS 12+; macOS 26+ uses native Liquid Glass
- Android API 21+
- Windows desktop targets supported by Flutter 3.47+

### Native glass under sheets and dialogs

Native iOS navigation reserves transparent space around its platform view for
the glass rim, shadow, and selection motion. The larger platform-view bounds include those
effects so Flutter drawers, bottom sheets, dialogs, and custom overlays can
cover them normally, while native glass remains unclipped. The extra
space does not change the bar’s layout size or position and does not intercept
taps. Native Duo navigation keeps its effects inside the full-window host.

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
