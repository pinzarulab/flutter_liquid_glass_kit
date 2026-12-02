import Flutter
import UIKit
import XCTest
@testable import flutter_liquid_glass_kit

private final class TestBinaryMessenger: NSObject, FlutterBinaryMessenger {
  var handlers: [String: FlutterBinaryMessageHandler] = [:]

  func send(onChannel channel: String, message: Data?) {}

  func send(
    onChannel channel: String,
    message: Data?,
    binaryReply callback: FlutterBinaryReply? = nil
  ) {
    callback?(nil)
  }

  func setMessageHandlerOnChannel(
    _ channel: String,
    binaryMessageHandler handler: FlutterBinaryMessageHandler? = nil
  ) -> FlutterBinaryMessengerConnection {
    handlers[channel] = handler
    return FlutterBinaryMessengerConnection(handlers.count)
  }

  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}
}

class RunnerTests: XCTestCase {

  func testNativeNavBarPlatterAlignmentHitTestingAndInPlaceUpdates() {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
    let root = UIViewController()
    window.rootViewController = root
    window.makeKeyAndVisible()

    let messenger = TestBinaryMessenger()
    let items: [[String: Any]] = [
      ["label": "Home", "iosSystemImage": "house", "iosSelectedSystemImage": "house.fill"],
      ["label": "Search", "iosSystemImage": "magnifyingglass", "badge": 3],
      ["label": "Saved", "iosSystemImage": "heart", "iosSelectedSystemImage": "heart.fill"],
    ]
    let mainArgs: [String: Any] = [
      "items": items,
      "effectPadding": 24.0,
      "dark": true,
      "currentIndex": 0,
      "showLabels": true,
    ]
    let mainNav = LiquidGlassNavBarView(
      frame: CGRect(x: 0, y: 740, width: 348, height: 112),
      viewIdentifier: 101,
      messenger: messenger,
      arguments: mainArgs
    )
    let splitNav = LiquidGlassNavBarView(
      frame: CGRect(x: 300, y: 740, width: 112, height: 112),
      viewIdentifier: 102,
      messenger: messenger,
      arguments: [
        "items": [["label": "Profile", "iosSystemImage": "person"]],
        "effectPadding": 24.0,
        "dark": true,
        "currentIndex": -1,
        "showLabels": true,
      ]
    )

    root.view.addSubview(mainNav.view())
    root.view.addSubview(splitNav.view())
    mainNav.view().layoutIfNeeded()
    splitNav.view().layoutIfNeeded()

    // Effect padding ring must not intercept touches, while the full 64pt bar height must hit-test.
    XCTAssertFalse(mainNav.view().point(inside: CGPoint(x: 12, y: 56), with: nil))
    XCTAssertTrue(mainNav.view().point(inside: CGPoint(x: 28, y: 56), with: nil))
    XCTAssertNotNil(mainNav.view().hitTest(CGPoint(x: 60, y: 80), with: nil))
    XCTAssertNotNil(splitNav.view().hitTest(CGPoint(x: 56, y: 56), with: nil))

    func findTabBar(in view: UIView) -> UITabBar? {
      if let bar = view as? UITabBar { return bar }
      for sub in view.subviews {
        if let found = findTabBar(in: sub) { return found }
      }
      return nil
    }

    let mainTabBar = try! XCTUnwrap(findTabBar(in: mainNav.view()))
    let splitTabBar = try! XCTUnwrap(findTabBar(in: splitNav.view()))

    if #available(iOS 26.0, *),
       let mainPlatter = mainTabBar.subviews.first,
       let splitPlatter = splitTabBar.subviews.first {
      let mainRect = mainPlatter.convert(mainPlatter.bounds, to: mainNav.view())
      let splitRect = splitPlatter.convert(splitPlatter.bounds, to: splitNav.view())
      XCTAssertGreaterThanOrEqual(mainRect.minX, 24, "mainRect=\(mainRect)")
      XCTAssertLessThanOrEqual(mainRect.maxX, 324, "mainRect=\(mainRect)")
      XCTAssertEqual(mainRect.midY, 56, accuracy: 1, "mainRect=\(mainRect)")
      XCTAssertGreaterThanOrEqual(mainRect.width, 270, "mainRect=\(mainRect)")
      XCTAssertGreaterThanOrEqual(mainRect.height, 62, "mainRect=\(mainRect)")
      XCTAssertEqual(splitRect.minX, 24, accuracy: 1, "splitRect=\(splitRect)")
      XCTAssertEqual(splitRect.midY, 56, accuracy: 1, "splitRect=\(splitRect)")
      XCTAssertEqual(splitRect.width, 64, accuracy: 1, "splitRect=\(splitRect)")
      XCTAssertGreaterThanOrEqual(splitRect.height, 62, "splitRect=\(splitRect)")
    }

    // Selection updates via "update" must not recreate UITabBarItem instances.
    let initialItems = try! XCTUnwrap(mainTabBar.items)
    let codec = FlutterStandardMethodCodec.sharedInstance()
    var updatedArgs = mainArgs
    updatedArgs["currentIndex"] = 2
    let callData = codec.encode(FlutterMethodCall(methodName: "update", arguments: updatedArgs))
    messenger.handlers["flutter_liquid_glass_kit/native_nav_bar_101"]?(callData) { _ in }
    let afterUpdateItems = try! XCTUnwrap(mainTabBar.items)
    XCTAssertEqual(initialItems.count, afterUpdateItems.count)
    for (lhs, rhs) in zip(initialItems, afterUpdateItems) {
      XCTAssertTrue(lhs === rhs)
    }
    XCTAssertTrue(mainTabBar.selectedItem === afterUpdateItems[2])
  }

}
