import AppKit
import SwiftUI

/// Standard titled window. Escape and Cmd-W close it; the app has no main menu,
/// so neither shortcut would otherwise reach it.
private final class SettingsWindow: NSWindow {
  override func cancelOperation(_ sender: Any?) {
    // A text field being edited (including the shortcut recorder) keeps Escape.
    if firstResponder is NSTextView {
      makeFirstResponder(nil)
    } else {
      performClose(nil)
    }
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
      event.charactersIgnoringModifiers == "w"
    {
      performClose(nil)
      return true
    }
    return super.performKeyEquivalent(with: event)
  }
}

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
  static let shared = SettingsWindowController()
  static let settingsWillCloseNotification = Notification.Name("OnTimeSettingsWillClose")

  private var window: NSWindow?

  func show() {
    let window = window ?? Self.makeWindow()
    window.delegate = self
    self.window = window
    NSApp.unhide(nil)
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }

  static func makeWindow(initialPane: OnTimeSettingsPane = .general) -> NSWindow {
    let hosting = NSHostingController(rootView: OnTimeSettingsView(initialPane: initialPane))
    // Let SwiftUI install the toolbar, but keep our own window title.
    hosting.sceneBridgingOptions = [.toolbars]
    hosting.sizingOptions = []

    let window = SettingsWindow(
      contentRect: NSRect(x: 0, y: 0, width: 780, height: 540),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered,
      defer: false
    )
    window.title = "OnTime Settings"
    window.contentViewController = hosting
    window.toolbarStyle = .unified
    window.isReleasedWhenClosed = false
    window.minSize = NSSize(width: 680, height: 460)
    window.setContentSize(NSSize(width: 780, height: 540))
    if !window.setFrameAutosaveName("OnTimeSettings") {
      window.center()
    }
    return window
  }

  func windowWillClose(_ notification: Notification) {
    NotificationCenter.default.post(name: Self.settingsWillCloseNotification, object: nil)
  }
}
