import SwiftUI

struct OnTimeAppearanceSettingsPane: View {
  @AppStorage(OnTimeSettingsKeys.menuBarIconSize) private var menuBarIconSize = MenuBarIconSize
    .default.rawValue
  @AppStorage(OnTimeSettingsKeys.menuBarIcon) private var menuBarIcon = MenuBarIcon.default.rawValue
  @AppStorage(OnTimeSettingsKeys.menuButtonSize) private var menuButtonSize = MenuButtonSize.default
    .rawValue
  @AppStorage(OnTimeSettingsKeys.menuButtonBrightness) private var menuButtonBrightness =
    MenuButtonBrightness.default.rawValue
  @AppStorage(OnTimeSettingsKeys.menuBarStyle) private var menuBarStyle = MenuBarStyle.default.rawValue
  @AppStorage(OnTimeSettingsKeys.menuBarFontStyle) private var menuBarFontStyle =
    MenuBarFontStyle.default.rawValue
  @AppStorage(OnTimeSettingsKeys.displayPrecision) private var displayPrecision =
    DisplayPrecision.default.rawValue

  var body: some View {
    Form {
      Section("Menu bar") {
        Picker("Style", selection: $menuBarStyle) {
          ForEach(MenuBarStyle.allCases) { style in
            Text(style.displayName).tag(style.rawValue)
          }
        }
        Picker("Font", selection: $menuBarFontStyle) {
          ForEach(MenuBarFontStyle.allCases) { style in
            Text(style.displayName).tag(style.rawValue)
          }
        }
        Picker("Icon", selection: $menuBarIcon) {
          ForEach(MenuBarIcon.allCases) { icon in
            Text(icon.displayName).tag(icon.rawValue)
          }
        }
        Picker("Icon size", selection: $menuBarIconSize) {
          ForEach(MenuBarIconSize.allCases) { size in
            Text(size.displayName).tag(size.rawValue)
          }
        }
        Picker(selection: $displayPrecision) {
          ForEach(DisplayPrecision.allCases) { precision in
            Text(precision.displayName).tag(precision.rawValue)
          }
        } label: {
          SettingsRowLabel(
            title: "Display precision",
            subtitle: "Countdown, Pomodoro, and stopwatch. Seconds is MM:SS; Tenths is MM:SS.T.")
        }
      }

      Section("Popover buttons") {
        Picker("Button size", selection: $menuButtonSize) {
          ForEach(MenuButtonSize.allCases) { size in
            Text(size.displayName).tag(size.rawValue)
          }
        }
        Picker("Button brightness", selection: $menuButtonBrightness) {
          ForEach(MenuButtonBrightness.allCases) { brightness in
            Text(brightness.displayName).tag(brightness.rawValue)
          }
        }
      }
    }
    .formStyle(.grouped)
    .onAppear {
      DisplayPrecision.migrateIfNeeded()
      if DisplayPrecision(rawValue: displayPrecision) == nil {
        displayPrecision = DisplayPrecision.current().rawValue
      }
      if MenuBarIconSize(rawValue: menuBarIconSize) == nil {
        menuBarIconSize = MenuBarIconSize.default.rawValue
      }
      if MenuBarIcon(rawValue: menuBarIcon) == nil {
        menuBarIcon = MenuBarIcon.default.rawValue
      }
      if MenuButtonSize(rawValue: menuButtonSize) == nil {
        menuButtonSize = MenuButtonSize.default.rawValue
      }
      if MenuButtonBrightness(rawValue: menuButtonBrightness) == nil {
        menuButtonBrightness = MenuButtonBrightness.default.rawValue
      }
    }
  }
}
