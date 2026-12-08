import SwiftUI
import XCTest

@testable import OnTime

@MainActor
final class SettingsLiquidGlassTests: XCTestCase {
  func testSidebarOrderExcludesAbout() {
    XCTAssertEqual(
      OnTimeSettingsPane.sidebarOrder.map(\.title),
      ["General", "Appearance", "Pomodoro", "Sound", "Shortcuts"]
    )
    XCTAssertEqual(OnTimeSettingsPane.about.title, "About")
  }

  func testUtilityActions() {
    XCTAssertEqual(
      OnTimeSettingsUtilityAction.allCases.map(\.rawValue),
      ["about", "close"]
    )
  }

  func testEveryPaneHasSymbolAndTint() {
    for pane in OnTimeSettingsPane.allCases {
      XCTAssertFalse(pane.systemImage.isEmpty)
      XCTAssertFalse(pane.title.isEmpty)
    }
  }
}
@MainActor
final class SettingsSnapshotLever: XCTestCase {
  func testSnapshotCurrentSettings() throws {
    let dir = ProcessInfo.processInfo.environment["ONTIME_SNAPSHOT_DIR"] ?? "/tmp/ontime-snap"
    try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    let root = OnTimeSettingsView(onClose: {}, onSelectAbout: {})
      .frame(width: 760, height: 560)
      .background(
        LinearGradient(colors: [.blue, .purple, .orange], startPoint: .topLeading, endPoint: .bottomTrailing))
    let host = NSHostingView(rootView: root)
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 760, height: 560), styleMask: [.borderless],
      backing: .buffered, defer: false)
    window.contentView = host
    window.orderFrontRegardless()
    RunLoop.main.run(until: Date().addingTimeInterval(1.0))
    let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
    host.cacheDisplay(in: host.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: dir + "/before-general.png"))
    window.orderOut(nil)
  }
}
