import SwiftUI

struct OnTimeSettingsView: View {
  @State private var selectedPane: OnTimeSettingsPane

  init(initialPane: OnTimeSettingsPane = .general) {
    _selectedPane = State(initialValue: initialPane)
  }

  var body: some View {
    NavigationSplitView {
      List(OnTimeSettingsPane.allCases, selection: sidebarSelection) { pane in
        SettingsPaneRow(pane: pane, isSelected: pane == selectedPane)
          .tag(pane)
      }
      .navigationSplitViewColumnWidth(min: 170, ideal: 190, max: 240)
      .toolbar(removing: .sidebarToggle)
    } detail: {
      paneContent
    }
  }

  /// The sidebar list selects through an optional binding; a click on empty space must not clear the pane.
  private var sidebarSelection: Binding<OnTimeSettingsPane?> {
    Binding(
      get: { selectedPane },
      set: { if let pane = $0 { selectedPane = pane } }
    )
  }

  @ViewBuilder
  private var paneContent: some View {
    switch selectedPane {
    case .general: OnTimeGeneralSettingsPane()
    case .appearance: OnTimeAppearanceSettingsPane()
    case .pomodoro: OnTimeTimerSettingsPane()
    case .sound: OnTimeSoundSettingsPane()
    case .shortcuts: OnTimeShortcutsSettingsPane()
    case .about: OnTimeAboutSettingsPane()
    }
  }
}

private struct SettingsPaneRow: View {
  let pane: OnTimeSettingsPane
  let isSelected: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var bounce = 0

  var body: some View {
    Label {
      Text(pane.title)
    } icon: {
      Image(systemName: pane.systemImage)
        .symbolEffect(.bounce, value: bounce)
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(.white)
        .frame(width: 24, height: 24)
        .background(pane.tint.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
    .onChange(of: isSelected) { _, nowSelected in
      if nowSelected && !reduceMotion { bounce += 1 }
    }
  }
}

#Preview {
  OnTimeSettingsView()
    .frame(width: 780, height: 540)
}
