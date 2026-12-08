import AppKit
import SwiftUI

struct OnTimeAboutSettingsPane: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var spin = 0.0

  private var versionString: String {
    let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
    return "Version \(v) (\(b))"
  }

  var body: some View {
    Form {
      Section {
        VStack(spacing: 6) {
          Button {
            guard !reduceMotion else { return }
            withAnimation(.spring(response: 0.8, dampingFraction: 0.45)) { spin += 360 }
          } label: {
            Image(nsImage: NSApp.applicationIconImage)
              .resizable()
              .frame(width: 96, height: 96)
              .rotationEffect(.degrees(spin))
          }
          .buttonStyle(.plain)
          .accessibilityLabel("OnTime icon")
          Text("OnTime")
            .font(.title.bold())
          Text("Privacy-first menu bar timer")
            .foregroundStyle(.secondary)
          Text(versionString)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
      }

      Section {
        LabeledContent("Updates") {
          // Don't go through NSApp.delegate: with SwiftUI's NSApplicationDelegateAdaptor
          // the cast to AppDelegate often fails and this button would silently do nothing.
          Button("Check for Updates…") { OnTimeUpdater.shared.checkForUpdates() }
        }
        LabeledContent("Quit OnTime") {
          Button("Quit") { NSApp.terminate(nil) }
            .keyboardShortcut("q", modifiers: [.command])
        }
      }
    }
    .formStyle(.grouped)
  }
}
