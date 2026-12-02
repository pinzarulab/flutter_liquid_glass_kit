import Flutter
import UIKit
import SwiftUI
import Combine

// MARK: - Plugin Entry Point

public class LiquidGlassKitPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger()
    registrar.register(LiquidGlassSurfaceFactory(messenger: messenger),
      withId: "flutter_liquid_glass_kit/glass_surface")
    registrar.register(LiquidGlassGroupFactory(messenger: messenger),
      withId: "flutter_liquid_glass_kit/glass_group")
    registrar.register(LiquidGlassNavBarFactory(messenger: messenger),
      withId: "flutter_liquid_glass_kit/native_nav_bar")
    registrar.register(LiquidGlassSystemNavigationFactory(messenger: messenger),
      withId: "flutter_liquid_glass_kit/system_navigation")
  }
}

// MARK: - PlatformView Factory

class LiquidGlassSurfaceFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    return LiquidGlassSurfaceView(
      frame: frame,
      viewIdentifier: viewId,
      arguments: args as? [String: Any]
    )
  }

  public func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    return FlutterStandardMessageCodec.sharedInstance()
  }
}

class LiquidGlassGroupFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    LiquidGlassGroupView(
      frame: frame,
      viewIdentifier: viewId,
      messenger: messenger
    )
  }

  public func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

// MARK: - Native iOS Navigation Bar Factory

class LiquidGlassNavBarFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    return LiquidGlassNavBarView(
      frame: frame,
      viewIdentifier: viewId,
      messenger: messenger,
      arguments: args as? [String: Any]
    )
  }

  public func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    return FlutterStandardMessageCodec.sharedInstance()
  }
}

// MARK: - PlatformView

class LiquidGlassSurfaceView: NSObject, FlutterPlatformView {
  private var _view: UIView
  private var hostingController: UIViewController?

  init(frame: CGRect, viewIdentifier viewId: Int64, arguments args: [String: Any]?) {
    _view = UIView(frame: frame)
    super.init()
    setupGlassView(frame: frame, args: args)
  }

  func view() -> UIView { _view }

  private func setupGlassView(frame: CGRect, args: [String: Any]?) {
    let radii = LiquidGlassCornerRadii(arguments: args)
    let tintOpacity = liquidGlassUnitValue(args?["tintOpacity"], fallback: 0.15)
    let borderOpacity = args?["borderOpacity"].map { liquidGlassUnitValue($0, fallback: 0.25) }
    let borderWidth = args?["borderWidth"].map { liquidGlassNonnegativeValue($0, fallback: 1) }
    let tintHex = args?["tintColorHex"] as? String
    let iosGlassStyle = args?["iosGlassStyle"] as? String ?? "system"
    let interactive = args?["interactive"] as? Bool ?? false
    let rootView: AnyView

    if #available(iOS 26.0, *) {
      rootView = AnyView(
        LiquidGlassSurface(
          cornerRadii: radii,
          tintOpacity: tintOpacity,
          tintColorHex: tintHex,
          borderOpacity: borderOpacity,
          borderWidth: borderWidth,
          iosGlassStyle: iosGlassStyle,
          interactive: interactive
        )
      )
    } else {
      rootView = AnyView(
        LegacyLiquidGlassSurface(
          cornerRadii: radii,
          tintOpacity: tintOpacity,
          tintColorHex: tintHex,
          borderOpacity: borderOpacity,
          borderWidth: borderWidth
        )
      )
    }

    let controller = UIHostingController(rootView: rootView)
    controller.view.frame = frame
    controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    controller.view.backgroundColor = .clear
    controller.view.isOpaque = false
    hostingController = controller
    _view = controller.view
  }

}

// MARK: - Page-Level Native Glass Host

private struct LiquidGlassSurfaceDescriptor: Identifiable {
  let id: Int64
  let frame: CGRect
  let cornerRadii: LiquidGlassCornerRadii
  let tintOpacity: Double
  let tintColorHex: String?
  let borderOpacity: Double?
  let borderWidth: Double?
  let iosGlassStyle: String
  let interactive: Bool

  init?(arguments: [String: Any]) {
    guard let identifier = arguments["id"] as? NSNumber else { return nil }
    let width = liquidGlassNonnegativeValue(arguments["width"], fallback: 0)
    let height = liquidGlassNonnegativeValue(arguments["height"], fallback: 0)
    guard width > 0, height > 0 else { return nil }

    id = identifier.int64Value
    frame = CGRect(
      x: liquidGlassFiniteNumber(arguments["x"], fallback: 0),
      y: liquidGlassFiniteNumber(arguments["y"], fallback: 0),
      width: width,
      height: height
    )
    cornerRadii = LiquidGlassCornerRadii(arguments: arguments)
    tintOpacity = liquidGlassUnitValue(arguments["tintOpacity"], fallback: 0.15)
    tintColorHex = arguments["tintColorHex"] as? String
    borderOpacity = arguments["borderOpacity"].map { liquidGlassUnitValue($0, fallback: 0.25) }
    borderWidth = arguments["borderWidth"].map { liquidGlassNonnegativeValue($0, fallback: 1) }
    iosGlassStyle = arguments["iosGlassStyle"] as? String ?? "system"
    interactive = arguments["interactive"] as? Bool ?? false
  }
}

private final class LiquidGlassGroupModel: ObservableObject {
  @Published var surfaces: [LiquidGlassSurfaceDescriptor] = []
}

private struct LegacyLiquidGlassGroup: View {
  @ObservedObject var model: LiquidGlassGroupModel

  var body: some View {
    ZStack(alignment: .topLeading) {
      Color.clear
      ForEach(model.surfaces) { surface in
        LegacyLiquidGlassSurface(
          cornerRadii: surface.cornerRadii,
          tintOpacity: surface.tintOpacity,
          tintColorHex: surface.tintColorHex,
          borderOpacity: surface.borderOpacity,
          borderWidth: surface.borderWidth
        )
        .frame(width: surface.frame.width, height: surface.frame.height)
        .offset(x: surface.frame.minX, y: surface.frame.minY)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }
}

@available(iOS 26.0, *)
private struct LiquidGlassGroup: View {
  @ObservedObject var model: LiquidGlassGroupModel

  var body: some View {
    GlassEffectContainer(spacing: 0) {
      ZStack(alignment: .topLeading) {
        Color.clear
        ForEach(model.surfaces) { surface in
          LiquidGlassSurface(
            cornerRadii: surface.cornerRadii,
            tintOpacity: surface.tintOpacity,
            tintColorHex: surface.tintColorHex,
            borderOpacity: surface.borderOpacity,
            borderWidth: surface.borderWidth,
            iosGlassStyle: surface.iosGlassStyle,
            interactive: surface.interactive
          )
          .frame(width: surface.frame.width, height: surface.frame.height)
          .offset(x: surface.frame.minX, y: surface.frame.minY)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
  }
}

private class LiquidGlassGroupView: NSObject, FlutterPlatformView {
  private let container: UIView
  private let channel: FlutterMethodChannel
  private let model = LiquidGlassGroupModel()
  private var hostingController: UIViewController?

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    messenger: FlutterBinaryMessenger
  ) {
    container = UIView(frame: frame)
    channel = FlutterMethodChannel(
      name: "flutter_liquid_glass_kit/glass_group_\(viewId)",
      binaryMessenger: messenger
    )
    super.init()
    setup(frame: frame)
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  func view() -> UIView { container }

  private func setup(frame: CGRect) {
    container.backgroundColor = .clear
    container.isOpaque = false
    container.clipsToBounds = true

    let rootView: AnyView
    if #available(iOS 26.0, *) {
      rootView = AnyView(LiquidGlassGroup(model: model))
    } else {
      rootView = AnyView(LegacyLiquidGlassGroup(model: model))
    }

    let controller = UIHostingController(rootView: rootView)
    controller.view.frame = container.bounds
    controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    controller.view.backgroundColor = .clear
    controller.view.isOpaque = false
    container.addSubview(controller.view)
    hostingController = controller

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      guard call.method == "setSurfaces" else {
        result(FlutterMethodNotImplemented)
        return
      }

      let rawSurfaces = call.arguments as? [[String: Any]] ?? []
      self.model.surfaces = rawSurfaces.compactMap(LiquidGlassSurfaceDescriptor.init)
      result(nil)
    }
  }
}

// MARK: - Native iOS Tab Bar

private final class LiquidGlassNativeTabBar: UITabBar {
  // Flutter positions the bar relative to MediaQuery safe areas; prevent UIKit
  // from shrinking the platter a second time near the window edge.
  override var safeAreaInsets: UIEdgeInsets { .zero }
}

// The platform view includes transparent space for UIKit's glass effects. Only
// the inset tab bar is interactive; its shadow must not intercept nearby taps.
private final class LiquidGlassNavigationContainer: UIView {
  // On iOS 26+, UITabBar insets its floating Liquid Glass platter inside its
  // bounds by 21pt on the leading, trailing, and bottom edges. Outsetting the
  // internal UITabBar frame aligns the visible platter and inner selection lens
  // with Flutter's allocated navigation bounds and preserves native padding.
  private static let liquidGlassPlatterOutsets = UIEdgeInsets(
    top: 1,
    left: -21,
    bottom: -20,
    right: -21
  )

  let contentView = UIView()
  weak var tabBar: UITabBar?
  var effectPadding: CGFloat = 0

  private var contentBounds: CGRect {
    CGRect(
      x: bounds.minX + effectPadding,
      y: bounds.minY + effectPadding,
      width: max(0, bounds.width - effectPadding * 2),
      height: max(0, bounds.height - effectPadding * 2)
    )
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let tabBar else { return }
    let target = contentBounds
    contentView.bounds = CGRect(origin: .zero, size: target.size)
    contentView.center = CGPoint(x: target.midX, y: target.midY)
    if #available(iOS 26.0, *) {
      tabBar.frame = contentView.bounds.inset(by: Self.liquidGlassPlatterOutsets)
    } else {
      tabBar.frame = contentView.bounds
    }
    tabBar.layoutIfNeeded()
  }

  override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
    contentView.bounds.contains(convert(point, to: contentView))
  }
}

class LiquidGlassNavBarView: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let container: LiquidGlassNavigationContainer
  private let tabBar: UITabBar
  private let channel: FlutterMethodChannel
  private var items: [UITabBarItem] = []
  private var itemDescriptors: NSArray = []
  private var lastShowLabels: Bool?
  private var lastAppearanceSignature: NSDictionary?
  private var disposed = false
  private var scrollCollapseScale: CGFloat = 0.82
  private var scrollAnimationDuration: TimeInterval = 0.28
  private var appearanceArguments: [String: Any]?

  init(
    frame: CGRect,
    viewIdentifier viewId: Int64,
    messenger: FlutterBinaryMessenger,
    arguments args: [String: Any]?
  ) {
    container = LiquidGlassNavigationContainer(frame: frame)
    tabBar = LiquidGlassNativeTabBar(frame: container.bounds)
    channel = FlutterMethodChannel(
      name: "flutter_liquid_glass_kit/native_nav_bar_\(viewId)",
      binaryMessenger: messenger
    )
    super.init()
    setup(frame: frame, args: args)
  }

  deinit {
    disposed = true
    NotificationCenter.default.removeObserver(self)
    tabBar.delegate = nil
    channel.setMethodCallHandler(nil)
  }

  func view() -> UIView { container }

  private func setup(frame: CGRect, args: [String: Any]?) {
    appearanceArguments = args
    container.backgroundColor = .clear
    container.isOpaque = false
    // The expanded platform-view bounds include UIKit's visual effects in
    // Flutter's overlay composition without clipping the native glass.
    container.effectPadding = CGFloat(
      liquidGlassNonnegativeValue(args?["effectPadding"], fallback: 0))
    container.clipsToBounds = false
    container.tabBar = tabBar
    container.contentView.backgroundColor = .clear
    container.contentView.clipsToBounds = false
    container.addSubview(container.contentView)

    tabBar.delegate = self
    tabBar.autoresizingMask = []
    tabBar.itemPositioning = .fill
    tabBar.isTranslucent = true
    tabBar.clipsToBounds = false
    tabBar.backgroundImage = UIImage()
    tabBar.shadowImage = UIImage()
    tabBar.layer.borderWidth = 0
    tabBar.layer.shadowOpacity = 0

    scrollCollapseScale = CGFloat(
      min(max(liquidGlassFiniteNumber(args?["scrollCollapseScale"], fallback: 0.82), 0.01), 1)
    )
    scrollAnimationDuration =
      liquidGlassNonnegativeValue(args?["scrollAnimationDurationMillis"], fallback: 280) / 1000

    applyAppearance(args: args)
    applyItems(args: args)
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(accessibilityAppearanceDidChange),
      name: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
      object: nil
    )
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(accessibilityAppearanceDidChange),
      name: UIAccessibility.darkerSystemColorsStatusDidChangeNotification,
      object: nil
    )

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }

      switch call.method {
      case "update":
        if let args = call.arguments as? [String: Any] {
          self.appearanceArguments = args
          let nextPadding = CGFloat(
            liquidGlassNonnegativeValue(args["effectPadding"], fallback: 0))
          if abs(self.container.effectPadding - nextPadding) > .ulpOfOne {
            self.container.effectPadding = nextPadding
            self.container.setNeedsLayout()
          }
          self.applyAppearance(args: args)
          self.applyItems(args: args)
        }
        result(nil)
      case "setCurrentIndex":
        if let index = call.arguments as? Int {
          self.setCurrentIndex(index, animated: true)
        }
        result(nil)
      case "setCollapsed":
        if let configuration = call.arguments as? [String: Any] {
          let collapsed = configuration["collapsed"] as? Bool ?? false
          self.scrollCollapseScale = CGFloat(
            min(max(liquidGlassFiniteNumber(configuration["scale"], fallback: 0.82), 0.01), 1)
          )
          self.scrollAnimationDuration =
            liquidGlassNonnegativeValue(configuration["durationMillis"], fallback: 280) / 1000
          self.setCollapsed(collapsed, animated: true)
        } else if let collapsed = call.arguments as? Bool {
          self.setCollapsed(collapsed, animated: true)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    container.contentView.addSubview(tabBar)
    container.setNeedsLayout()
    container.layoutIfNeeded()
  }

  private func applyAppearance(args: [String: Any]?) {
    let dark = args?["dark"] as? Bool ?? true
    let tintHex = args?["tintColorHex"] as? String ?? "#FF000000"
    let requestedTintOpacity = CGFloat(
      liquidGlassUnitValue(args?["tintOpacity"], fallback: 0.26)
    )
    let highContrast = UIAccessibility.isDarkerSystemColorsEnabled
    let reduceTransparency = UIAccessibility.isReduceTransparencyEnabled
    let activeHex = args?["activeColorHex"] as? String ?? "#FFFFFFFF"
    let inactiveHex = args?["inactiveColorHex"] as? String ?? "#99FFFFFF"

    let signature: NSDictionary = [
      "dark": dark,
      "tintColorHex": tintHex,
      "tintOpacity": Double(requestedTintOpacity),
      "highContrast": highContrast,
      "reduceTransparency": reduceTransparency,
      "activeColorHex": activeHex,
      "inactiveColorHex": inactiveHex,
    ]
    guard lastAppearanceSignature != signature else { return }
    lastAppearanceSignature = signature

    container.overrideUserInterfaceStyle = dark ? .dark : .light
    let tintColor = liquidGlassColor(from: tintHex)
    let tintOpacity = min(
      1,
      reduceTransparency
        ? max(requestedTintOpacity, 0.82)
        : requestedTintOpacity + (highContrast ? 0.20 : 0)
    )
    let activeColor = liquidGlassColor(from: activeHex)
    let inactiveColor = liquidGlassColor(from: inactiveHex)

    let appearance = UITabBarAppearance()
    appearance.configureWithTransparentBackground()
    appearance.backgroundEffect = reduceTransparency
      ? nil
      : UIBlurEffect(style: dark ? .systemUltraThinMaterialDark : .systemUltraThinMaterialLight)
    appearance.backgroundColor = tintColor.withAlphaComponent(tintOpacity)
    appearance.shadowColor = highContrast
      ? UIColor.white.withAlphaComponent(0.45)
      : .clear

    func configureItemAppearance(_ style: UITabBarItemAppearance.Style) -> UITabBarItemAppearance {
      let itemAppearance = UITabBarItemAppearance(style: style)
      itemAppearance.normal.iconColor = inactiveColor
      itemAppearance.normal.titleTextAttributes = [
        .foregroundColor: inactiveColor,
        .font: UIFont.systemFont(ofSize: 10, weight: .medium)
      ]
      itemAppearance.selected.iconColor = activeColor
      itemAppearance.selected.titleTextAttributes = [
        .foregroundColor: activeColor,
        .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
      ]
      return itemAppearance
    }

    appearance.stackedItemPositioning = .fill
    appearance.stackedLayoutAppearance = configureItemAppearance(.stacked)
    appearance.inlineLayoutAppearance = configureItemAppearance(.inline)
    appearance.compactInlineLayoutAppearance = configureItemAppearance(.compactInline)

    tabBar.standardAppearance = appearance
    if #available(iOS 15.0, *) {
      tabBar.scrollEdgeAppearance = appearance
    }
    tabBar.tintColor = activeColor
    tabBar.unselectedItemTintColor = inactiveColor
    tabBar.backgroundColor = .clear
  }

  @objc private func accessibilityAppearanceDidChange() {
    lastAppearanceSignature = nil
    applyAppearance(args: appearanceArguments)
  }

  private func applyItems(args: [String: Any]?) {
    let showLabels = args?["showLabels"] as? Bool ?? true
    let rawItems = args?["items"] as? [[String: Any]] ?? []
    let selectedIndex = args?["currentIndex"] as? Int ?? 0

    if lastShowLabels != showLabels || !itemDescriptors.isEqual(to: rawItems) {
      lastShowLabels = showLabels
      itemDescriptors = NSArray(array: rawItems)

      if items.count == rawItems.count {
        for (index, raw) in rawItems.enumerated() {
          let item = items[index]
          item.title = showLabels ? (raw["label"] as? String ?? "") : nil
          item.image = liquidGlassNavigationImage(raw)
          item.selectedImage = liquidGlassNavigationImage(raw, selected: true)
          if let badge = raw["badge"] as? Int, badge > 0 {
            item.badgeValue = "\(badge)"
            item.badgeColor = .systemRed
          } else {
            item.badgeValue = nil
          }
        }
      } else {
        items = rawItems.enumerated().map { index, raw in
          let label = showLabels ? (raw["label"] as? String ?? "") : nil
          let item = UITabBarItem(
            title: label,
            image: liquidGlassNavigationImage(raw),
            selectedImage: liquidGlassNavigationImage(raw, selected: true)
          )
          item.tag = index
          if let badge = raw["badge"] as? Int, badge > 0 {
            item.badgeValue = "\(badge)"
            item.badgeColor = .systemRed
          }
          return item
        }
        tabBar.items = items
      }
    }

    setCurrentIndex(selectedIndex, animated: false)
  }

  private func setCurrentIndex(_ index: Int, animated: Bool) {
    if index < 0 {
      if tabBar.selectedItem != nil {
        tabBar.selectedItem = nil
      }
      return
    }
    guard items.indices.contains(index) else { return }
    let target = items[index]
    guard tabBar.selectedItem !== target else { return }
    tabBar.selectedItem = target
    if animated {
      animateSelectedItem(index: index)
    }
  }

  private func setCollapsed(_ collapsed: Bool, animated: Bool) {
    let scale = collapsed ? scrollCollapseScale : 1
    let transform = CGAffineTransform(scaleX: scale, y: scale)
    guard
      animated,
      scrollAnimationDuration > 0,
      !UIAccessibility.isReduceMotionEnabled
    else {
      container.contentView.transform = transform
      return
    }

    UIView.animate(
      withDuration: scrollAnimationDuration,
      delay: 0,
      usingSpringWithDamping: 0.86,
      initialSpringVelocity: 0.2,
      options: [.allowUserInteraction, .beginFromCurrentState],
      animations: {
        self.container.contentView.transform = transform
      }
    )
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    let selectedIndex = item.tag
    DispatchQueue.main.async { [weak self] in
      guard let self = self, !self.disposed else { return }
      self.animateSelectedItem(index: selectedIndex)
      self.channel.invokeMethod("tap", arguments: selectedIndex)
    }
  }

  private func animateSelectedItem(index: Int) {
    guard !UIAccessibility.isReduceMotionEnabled else { return }
    guard
      let selectedView = tabBar.subviews
        .compactMap({ $0 as? UIControl })
        .sorted(by: { $0.frame.minX < $1.frame.minX })
        .enumerated()
        .first(where: { $0.offset == index })?
        .element
    else { return }

    selectedView.transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
    UIView.animate(
      withDuration: 0.42,
      delay: 0,
      usingSpringWithDamping: 0.62,
      initialSpringVelocity: 0.8,
      options: [.allowUserInteraction, .beginFromCurrentState],
      animations: {
        selectedView.transform = .identity
      }
    )
  }

}

/// Converts Flutter's `#AARRGGBB` colour representation to UIKit colour.
private func liquidGlassColor(from hex: String) -> UIColor {
  var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
  if value.hasPrefix("#") { value.removeFirst() }
  guard value.count == 6 || value.count == 8, let raw = UInt64(value, radix: 16) else {
    return .white
  }

  let alpha: CGFloat
  let red: CGFloat
  let green: CGFloat
  let blue: CGFloat
  if value.count == 8 {
    alpha = CGFloat((raw >> 24) & 0xFF) / 255
    red = CGFloat((raw >> 16) & 0xFF) / 255
    green = CGFloat((raw >> 8) & 0xFF) / 255
    blue = CGFloat(raw & 0xFF) / 255
  } else {
    alpha = 1
    red = CGFloat((raw >> 16) & 0xFF) / 255
    green = CGFloat((raw >> 8) & 0xFF) / 255
    blue = CGFloat(raw & 0xFF) / 255
  }
  return UIColor(red: red, green: green, blue: blue, alpha: alpha)
}

private func liquidGlassFiniteNumber(_ value: Any?, fallback: Double) -> Double {
  guard let number = value as? NSNumber else {
    return fallback
  }
  let candidate = number.doubleValue
  return candidate.isFinite ? candidate : fallback
}

private func liquidGlassUnitValue(_ value: Any?, fallback: Double) -> Double {
  min(max(liquidGlassFiniteNumber(value, fallback: fallback), 0), 1)
}

private func liquidGlassNonnegativeValue(_ value: Any?, fallback: Double) -> Double {
  max(liquidGlassFiniteNumber(value, fallback: fallback), 0)
}

// MARK: - SwiftUI Surfaces

struct LiquidGlassCornerRadii {
  let topLeft: CGFloat
  let topRight: CGFloat
  let bottomRight: CGFloat
  let bottomLeft: CGFloat

  init(arguments: [String: Any]?) {
    func radius(_ key: String) -> CGFloat {
      CGFloat(liquidGlassNonnegativeValue(arguments?[key], fallback: 24))
    }
    topLeft = radius("topLeftRadius")
    topRight = radius("topRightRadius")
    bottomRight = radius("bottomRightRadius")
    bottomLeft = radius("bottomLeftRadius")
  }
}

struct LiquidGlassRoundedShape: Shape {
  let radii: LiquidGlassCornerRadii

  func path(in rect: CGRect) -> Path {
    let maximumRadius = min(rect.width, rect.height) / 2
    let topLeft = min(max(radii.topLeft, 0), maximumRadius)
    let topRight = min(max(radii.topRight, 0), maximumRadius)
    let bottomRight = min(max(radii.bottomRight, 0), maximumRadius)
    let bottomLeft = min(max(radii.bottomLeft, 0), maximumRadius)

    var path = Path()
    path.move(to: CGPoint(x: rect.minX + topLeft, y: rect.minY))
    path.addLine(to: CGPoint(x: rect.maxX - topRight, y: rect.minY))
    if topRight > 0 {
      path.addArc(
        center: CGPoint(x: rect.maxX - topRight, y: rect.minY + topRight),
        radius: topRight,
        startAngle: .degrees(-90),
        endAngle: .degrees(0),
        clockwise: false
      )
    }
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - bottomRight))
    if bottomRight > 0 {
      path.addArc(
        center: CGPoint(x: rect.maxX - bottomRight, y: rect.maxY - bottomRight),
        radius: bottomRight,
        startAngle: .degrees(0),
        endAngle: .degrees(90),
        clockwise: false
      )
    }
    path.addLine(to: CGPoint(x: rect.minX + bottomLeft, y: rect.maxY))
    if bottomLeft > 0 {
      path.addArc(
        center: CGPoint(x: rect.minX + bottomLeft, y: rect.maxY - bottomLeft),
        radius: bottomLeft,
        startAngle: .degrees(90),
        endAngle: .degrees(180),
        clockwise: false
      )
    }
    path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + topLeft))
    if topLeft > 0 {
      path.addArc(
        center: CGPoint(x: rect.minX + topLeft, y: rect.minY + topLeft),
        radius: topLeft,
        startAngle: .degrees(180),
        endAngle: .degrees(270),
        clockwise: false
      )
    }
    path.closeSubpath()
    return path
  }
}

struct LegacyLiquidGlassSurface: View {
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Environment(\.colorSchemeContrast) private var contrast

  let cornerRadii: LiquidGlassCornerRadii
  let tintOpacity: Double
  let tintColorHex: String?
  let borderOpacity: Double?
  let borderWidth: Double?

  private var tintColor: Color {
    Color(uiColor: liquidGlassColor(from: tintColorHex ?? "#FFFFFFFF"))
  }

  private var effectiveTintOpacity: Double {
    min(max(tintOpacity + (contrast == .increased ? 0.20 : 0), 0), 1)
  }

  var body: some View {
    let shape = LiquidGlassRoundedShape(radii: cornerRadii)
    ZStack {
      if reduceTransparency {
        shape.fill(tintColor.opacity(max(effectiveTintOpacity, 0.82)))
      } else {
        shape.fill(.ultraThinMaterial)
        shape.fill(tintColor.opacity(effectiveTintOpacity))
      }
    }
    .overlay(
      shape.stroke(
        Color.white.opacity(borderOpacity ?? (contrast == .increased ? 0.58 : 0.25)),
        lineWidth: borderWidth ?? (contrast == .increased ? 1.5 : 1)
      )
    )
    .clipShape(shape)
  }
}

@available(iOS 26.0, *)
struct LiquidGlassSurface: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Environment(\.colorSchemeContrast) private var contrast

  let cornerRadii: LiquidGlassCornerRadii
  let tintOpacity: Double
  let tintColorHex: String?
  let borderOpacity: Double?
  let borderWidth: Double?
  let iosGlassStyle: String
  let interactive: Bool

  private var tintColor: Color {
    Color(uiColor: liquidGlassColor(from: tintColorHex ?? "#FFFFFFFF"))
  }

  private var effectiveTintOpacity: Double {
    min(max(tintOpacity + (contrast == .increased ? 0.20 : 0), 0), 1)
  }

  private var glassStyle: Glass {
    iosGlassStyle == "clear" ? Glass.clear : Glass.regular
  }

  var body: some View {
    let shape = LiquidGlassRoundedShape(radii: cornerRadii)
    if reduceTransparency {
      shape
        .fill(tintColor.opacity(max(effectiveTintOpacity, 0.82)))
        .overlay(
          shape.stroke(
            Color.white.opacity(borderOpacity ?? (contrast == .increased ? 0.64 : 0.36)),
            lineWidth: borderWidth ?? (contrast == .increased ? 1.5 : 1)
          )
        )
    } else {
      Color.clear
        .glassEffect(
          glassStyle
            .tint(tintColor.opacity(effectiveTintOpacity))
            .interactive(interactive && !reduceMotion),
          in: shape
        )
    }
  }
}

// Explicit SF Symbols keep their native tinting. Flutter icon snapshots already
// contain the resolved active/inactive colors and may be multicolor images.
func liquidGlassNavigationImage(_ item: [String: Any], selected: Bool = false) -> UIImage? {
  if selected, let symbol = item["iosSelectedSystemImage"] as? String,
     let image = UIImage(systemName: symbol) { return image }
  if let symbol = item["iosSystemImage"] as? String,
     let image = UIImage(systemName: symbol) { return image }
  let bytes = (selected ? item["selectedIconPng"] : nil) as? FlutterStandardTypedData
    ?? item["iconPng"] as? FlutterStandardTypedData
  guard let bytes else { return nil }
  let scale = max(1, (item["iconScale"] as? NSNumber)?.doubleValue ?? 3)
  return UIImage(data: bytes.data, scale: CGFloat(scale))?.withRenderingMode(.alwaysOriginal)
}
