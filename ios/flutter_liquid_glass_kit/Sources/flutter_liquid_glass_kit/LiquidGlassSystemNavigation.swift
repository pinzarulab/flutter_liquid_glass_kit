import Flutter
import UIKit

/// A regular UIKit tab controller. UIKit owns Duo placement, glass and corners.
final class LiquidGlassSystemNavigationFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64,
              arguments args: Any?) -> FlutterPlatformView {
    LiquidGlassSystemNavigationView(frame: frame, viewId: viewId,
      messenger: messenger, arguments: args as? [String: Any] ?? [:])
  }
}

private final class SystemTabController: UITabBarController {
  var onLayout: (() -> Void)?

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    onLayout?()
  }
}

private final class SystemNavigationHost: UIView {
  var onAttach: (() -> Void)?
  var onLayout: (() -> Void)?
  weak var interactiveView: UIView?
  var usesVerticalControls = false

  override func didMoveToWindow() {
    super.didMoveToWindow()
    if window != nil { onAttach?() }
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    onLayout?()
  }

  // The transparent content area belongs to Flutter; only system controls
  // should receive native touches.
  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    guard usesVerticalControls,
          let hit = super.hitTest(point, with: event) else { return nil }
    if let bar = interactiveView,
       bar.convert(bar.bounds, to: self).contains(point) { return hit }
    var ancestor: UIView? = hit
    while let view = ancestor, view !== self {
      if view is UIControl || view is UIScrollView { return hit }
      ancestor = view.superview
    }
    return nil
  }
}

private final class LiquidGlassSystemNavigationView: NSObject,
  FlutterPlatformView, UITabBarControllerDelegate {
  private let host: SystemNavigationHost
  private let controller = SystemTabController()
  private let channel: FlutterMethodChannel
  private var descriptors: NSArray = []
  private var lastContentFrame: CGRect?
  private var lastVerticalControls: Bool?

  init(frame: CGRect, viewId: Int64, messenger: FlutterBinaryMessenger,
       arguments: [String: Any]) {
    host = SystemNavigationHost(frame: frame)
    channel = FlutterMethodChannel(
      name: "flutter_liquid_glass_kit/system_navigation_\(viewId)",
      binaryMessenger: messenger)
    super.init()
    controller.delegate = self
    controller.view.backgroundColor = .clear
    controller.view.clipsToBounds = false
    // The full-window host already contains the effect area on Duo.
    controller.tabBar.clipsToBounds = false
    host.interactiveView = controller.tabBar
    host.isUserInteractionEnabled = false
    controller.tabBar.alpha = 0
    if #available(iOS 18.0, *) { controller.mode = .tabBar }
    host.backgroundColor = .clear
    host.clipsToBounds = false
    host.onAttach = { [weak self] in self?.attachController() }
    host.onLayout = { [weak self] in
      guard let self else { return }
      self.controller.view.frame = self.host.bounds
    }
    controller.onLayout = { [weak self] in self?.reportContentFrame() }
    update(arguments)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(nil); return }
      switch call.method {
      case "update":
        if let args = call.arguments as? [String: Any] { self.update(args) }
        result(nil)
      case "getContentFrame":
        self.lastContentFrame = nil
        self.controller.view.setNeedsLayout()
        self.controller.view.layoutIfNeeded()
        self.reportContentFrame()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
    controller.delegate = nil
    controller.willMove(toParent: nil)
    controller.view.removeFromSuperview()
    controller.removeFromParent()
  }

  func view() -> UIView { host }

  private func attachController() {
    guard controller.parent == nil else { return }
    var responder: UIResponder? = host.next
    while let current = responder {
      if let parent = current as? UIViewController {
        parent.addChild(controller)
        controller.view.frame = host.bounds
        host.addSubview(controller.view)
        controller.didMove(toParent: parent)
        controller.view.setNeedsLayout()
        return
      }
      responder = current.next
    }
  }

  private func update(_ args: [String: Any]) {
    controller.overrideUserInterfaceStyle = args["dark"] as? Bool == true ? .dark : .light
    let rawItems = args["items"] as? [[String: Any]] ?? []
    if !descriptors.isEqual(to: rawItems) {
      descriptors = NSArray(array: rawItems)
      let pages = rawItems.map { raw in
        let page = UIViewController()
        page.view.backgroundColor = .clear
        page.tabBarItem = UITabBarItem(title: raw["label"] as? String,
          image: liquidGlassNavigationImage(raw),
          selectedImage: liquidGlassNavigationImage(raw, selected: true))
        if let badge = raw["badge"] as? Int, badge > 0 {
          page.tabBarItem.badgeValue = String(badge)
        }
        return page
      }
      if #available(iOS 18.0, *) {
        controller.tabs = rawItems.enumerated().map { index, raw in
          let tab = UITab(title: raw["label"] as? String ?? "",
            image: pages[index].tabBarItem.image,
            identifier: "liquid-glass-tab-\(index)",
            viewControllerProvider: { _ in pages[index] })
          tab.badgeValue = pages[index].tabBarItem.badgeValue
          tab.preferredPlacement = .fixed
          if tab.responds(to: NSSelectorFromString("setSelectedImage:")) {
            tab.setValue(pages[index].tabBarItem.selectedImage, forKey: "selectedImage")
          }
          return tab
        }
      } else {
        controller.viewControllers = pages
      }
    }
    // Public iOS 27 API, queried at runtime to keep iOS 26 SDK compatibility.
    if controller.responds(to: NSSelectorFromString("setProminentTabIdentifier:")) {
      let identifier = args["separateLastItem"] as? Bool == true && !rawItems.isEmpty
        ? "liquid-glass-tab-\(rawItems.count - 1)" : nil
      controller.setValue(identifier, forKey: "prominentTabIdentifier")
    }
    let index = args["currentIndex"] as? Int ?? 0
    if #available(iOS 18.0, *), controller.tabs.indices.contains(index) {
      controller.selectedTab = controller.tabs[index]
    } else if controller.viewControllers?.indices.contains(index) == true {
      controller.selectedIndex = index
    }
    controller.view.setNeedsLayout()
  }

  private func reportContentFrame() {
    guard host.window != nil, let content = controller.selectedViewController?.view else { return }
    let frame = content.convert(content.safeAreaLayoutGuide.layoutFrame, to: host)
    let barFrame = controller.tabBar.convert(controller.tabBar.bounds, to: host)
    // Ask the actual system control geometry, rather than guessing from the
    // screen size or device name. UIKit chooses the status-bar edge in Duo
    // poses and Split View. Horizontal navigation stays with the Flutter shell
    // so its configured highlight animation remains available.
    let vertical = !barFrame.isEmpty && barFrame.height > barFrame.width
    host.usesVerticalControls = vertical
    host.isUserInteractionEnabled = vertical
    controller.tabBar.alpha = vertical ? 1 : 0
    guard !frame.isEmpty,
          frame != lastContentFrame || vertical != lastVerticalControls else { return }
    lastContentFrame = frame
    lastVerticalControls = vertical
    DispatchQueue.main.async { [weak self] in
      self?.channel.invokeMethod("layout", arguments: [
        "contentFrame": [frame.minX, frame.minY, frame.width, frame.height],
        "vertical": vertical,
      ])
    }
  }

  func tabBarController(_ tabBarController: UITabBarController,
                       didSelect viewController: UIViewController) {
    if #available(iOS 18.0, *), !tabBarController.tabs.isEmpty { return }
    channel.invokeMethod("tap", arguments: tabBarController.selectedIndex)
  }

  @available(iOS 18.0, *)
  func tabBarController(_ tabBarController: UITabBarController,
                       didSelectTab selectedTab: UITab, previousTab: UITab?) {
    guard let index = tabBarController.tabs.firstIndex(of: selectedTab) else { return }
    channel.invokeMethod("tap", arguments: index)
  }
}
