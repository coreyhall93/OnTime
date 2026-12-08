import AppKit
import SwiftUI
import XCTest

@testable import OnTime

@MainActor
final class SettingsTests: XCTestCase {
  func testSidebarOrderEndsWithAbout() {
    XCTAssertEqual(
      OnTimeSettingsPane.allCases.map(\.title),
      ["General", "Appearance", "Pomodoro", "Sound", "Shortcuts", "About"]
    )
  }

  func testEveryPaneHasSymbolAndTitle() {
    for pane in OnTimeSettingsPane.allCases {
      XCTAssertFalse(pane.systemImage.isEmpty)
      XCTAssertFalse(pane.title.isEmpty)
    }
  }

  func testWindowIsAStandardReusableWindow() {
    let window = SettingsWindowController.makeWindow()
    window.setFrameAutosaveName("")
    XCTAssertEqual(window.title, "OnTime Settings")
    XCTAssertTrue(window.styleMask.isSuperset(of: [.titled, .closable, .resizable]))
    XCTAssertFalse(window.isReleasedWhenClosed)
    XCTAssertGreaterThanOrEqual(window.minSize.width, 680)
  }

  func testEscapeAndCommandWCloseTheWindow() throws {
    for close in [
      { (window: NSWindow) in window.cancelOperation(nil) },
      { (window: NSWindow) in
        let event = try! XCTUnwrap(
          NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: "w",
            charactersIgnoringModifiers: "w", isARepeat: false, keyCode: 13))
        XCTAssertTrue(window.performKeyEquivalent(with: event))
      },
    ] {
      let window = SettingsWindowController.makeWindow()
      window.setFrameAutosaveName("")
      let closed = expectation(forNotification: NSWindow.willCloseNotification, object: window)
      close(window)
      wait(for: [closed], timeout: 2)
    }
  }

  func testMenuBarIconSizesGrow() {
    XCTAssertEqual(MenuBarIconSize.allCases.map(\.pointSize), [16, 18, 20])
  }

  func testCycleStripDrawsFocusBreaksThenLongBreak() {
    let segments = PomodoroCycleStrip.segments(work: 25, shortBreak: 5, longBreak: 15, cycles: 3)
    XCTAssertEqual(
      segments.map(\.kind), [.work, .shortBreak, .work, .shortBreak, .work, .longBreak])
    XCTAssertEqual(segments.map(\.minutes), [25, 5, 25, 5, 25, 15])
  }

  func testCycleStripCapsLongSets() {
    let segments = PomodoroCycleStrip.segments(work: 25, shortBreak: 5, longBreak: 15, cycles: 100)
    XCTAssertEqual(segments.count, PomodoroCycleStrip.maxDrawnCycles * 2)
    XCTAssertFalse(segments.contains { $0.kind == .longBreak })
  }

  func testCycleCaption() {
    XCTAssertEqual(
      PomodoroCycleStrip.caption(work: 25, shortBreak: 5, longBreak: 15, cycles: 4, loops: false),
      "4 × 25 min focus, 5 min breaks, then 15 min")
    XCTAssertEqual(
      PomodoroCycleStrip.caption(work: 50, shortBreak: 10, longBreak: 30, cycles: 1, loops: true),
      "1 × 50 min focus, then 30 min, on loop")
  }
}

@MainActor
final class TonePreviewPlayerTests: XCTestCase {
  func testPreviewCachesBuiltInPlayersAndStopSilencesThem() {
    let player = TonePreviewPlayer()
    player.play(toneRawValue: NotificationTone.wakeUp.rawValue, gain: 0)
    let first = player.cachedPlayers[NotificationTone.wakeUp.rawValue]
    XCTAssertNotNil(first)

    player.play(toneRawValue: NotificationTone.wakeUp.rawValue, gain: 0)
    XCTAssertTrue(player.cachedPlayers[NotificationTone.wakeUp.rawValue] === first)
    XCTAssertEqual(player.cachedPlayers.count, 1)

    player.stop()
    XCTAssertFalse(player.isPlaying)
    XCTAssertEqual(first?.isPlaying, false)
  }

  func testStartingAnotherToneStopsTheFirst() {
    let player = TonePreviewPlayer()
    player.play(toneRawValue: NotificationTone.wakeUp.rawValue, gain: 0)
    let first = player.cachedPlayers[NotificationTone.wakeUp.rawValue]
    player.play(toneRawValue: NotificationTone.rush.rawValue, gain: 0)
    XCTAssertEqual(first?.isPlaying, false)
    player.stop()
  }
}

/// Renders every settings pane in light and dark to PNGs. Set `ONTIME_SNAPSHOT_DIR` to run it:
/// `TEST_RUNNER_ONTIME_SNAPSHOT_DIR=<dir> xcodebuild test ... -only-testing:OnTimeTests/SettingsSnapshotTests`
@MainActor
final class SettingsSnapshotTests: XCTestCase {
  private static let size = NSSize(width: 780, height: 540)

  func testWritePaneSnapshots() throws {
    guard let dir = ProcessInfo.processInfo.environment["ONTIME_SNAPSHOT_DIR"], !dir.isEmpty else {
      throw XCTSkip("Set ONTIME_SNAPSHOT_DIR to write settings snapshots.")
    }
    try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

    let appearances: [(name: String, appearance: NSAppearance.Name)] = [
      ("light", .aqua), ("dark", .darkAqua),
    ]
    for (name, appearanceName) in appearances {
      for pane in OnTimeSettingsPane.allCases {
        let png = try render(pane: pane, appearance: NSAppearance(named: appearanceName)!)
        try png.write(to: URL(fileURLWithPath: "\(dir)/\(pane.rawValue)-\(name).png"))
      }
    }
  }

  private func render(pane: OnTimeSettingsPane, appearance: NSAppearance) throws -> Data {
    let window = SettingsWindowController.makeWindow(initialPane: pane)
    window.setFrameAutosaveName("")
    window.appearance = appearance
    window.setContentSize(Self.size)
    NSApp.setActivationPolicy(.regular)
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
    defer { window.close() }
    RunLoop.main.run(until: Date().addingTimeInterval(1.5))

    if let png = windowServerPNG(of: window) { return png }

    // The theme frame is the window's whole surface, title bar included.
    let frame = try XCTUnwrap(window.contentView?.superview)
    let rep = try XCTUnwrap(frame.bitmapImageRepForCachingDisplay(in: frame.bounds))
    frame.cacheDisplay(in: frame.bounds, to: rep)
    return try XCTUnwrap(rep.representation(using: .png, properties: [:]))
  }

  /// Asks the window server for this window's pixels, which keeps sidebar vibrancy that
  /// `cacheDisplay` drops. The API is obsolete in the SDK but still present at runtime, and
  /// capturing your own window needs no screen-recording permission. Nil when unavailable.
  private func windowServerPNG(of window: NSWindow) -> Data? {
    typealias CaptureFn = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
    guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage")
    else { return nil }
    let capture = unsafeBitCast(symbol, to: CaptureFn.self)
    let includingWindow: UInt32 = 1 << 3
    let ignoreFraming: UInt32 = 1 << 0
    guard
      let image = capture(
        .null, includingWindow, UInt32(window.windowNumber), ignoreFraming
      )?.takeRetainedValue()
    else { return nil }
    return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
  }
}
