import AppKit
import SwiftUI

struct OnTimeTimerSettingsPane: View {
  @AppStorage(OnTimeSettingsKeys.pomodoroWorkMinutes) private var pomodoroWorkMinutes =
    PomodoroDefaults.workMinutes
  @AppStorage(OnTimeSettingsKeys.pomodoroShortBreakMinutes) private var pomodoroShortBreakMinutes =
    PomodoroDefaults.shortBreakMinutes
  @AppStorage(OnTimeSettingsKeys.pomodoroLongBreakMinutes) private var pomodoroLongBreakMinutes =
    PomodoroDefaults.longBreakMinutes
  @AppStorage(OnTimeSettingsKeys.pomodoroCyclesPerSet) private var pomodoroCyclesPerSet =
    PomodoroDefaults.cyclesPerSet
  @AppStorage(OnTimeSettingsKeys.pomodoroShouldLoop) private var pomodoroShouldLoop =
    PomodoroDefaults.shouldLoop
  @AppStorage(OnTimeSettingsKeys.pauseAfterBreak) private var pauseAfterBreak = false

  var body: some View {
    Form {
      Section("Durations (minutes)") {
        timerNumberRow(
          "Work interval", value: $pomodoroWorkMinutes,
          maximum: PomodoroDefaults.maximumDurationMinutes)
        timerNumberRow(
          "Short break", value: $pomodoroShortBreakMinutes,
          maximum: PomodoroDefaults.maximumDurationMinutes)
        timerNumberRow(
          "Long break", value: $pomodoroLongBreakMinutes,
          maximum: PomodoroDefaults.maximumDurationMinutes)
        timerNumberRow(
          "Cycles per set", value: $pomodoroCyclesPerSet,
          maximum: PomodoroDefaults.maximumCyclesPerSet)
      }

      Section("Behavior") {
        Toggle("Loop continuously", isOn: $pomodoroShouldLoop)
        Toggle(isOn: $pauseAfterBreak) {
          SettingsRowLabel(
            title: "Pause after break", subtitle: "Next work phase waits until you resume.")
        }
        LabeledContent("Restore defaults") {
          Button("Restore") { resetPomodoroSettings() }
        }
      }
    }
    .formStyle(.grouped)
  }

  private func resetPomodoroSettings() {
    pomodoroWorkMinutes = PomodoroDefaults.workMinutes
    pomodoroShortBreakMinutes = PomodoroDefaults.shortBreakMinutes
    pomodoroLongBreakMinutes = PomodoroDefaults.longBreakMinutes
    pomodoroCyclesPerSet = PomodoroDefaults.cyclesPerSet
    pomodoroShouldLoop = PomodoroDefaults.shouldLoop
    pauseAfterBreak = false
  }

  private func timerNumberRow(
    _ title: String,
    value: Binding<Int>,
    maximum: Int
  ) -> some View {
    HStack(spacing: 4) {
      Text(title)
      Spacer()
      HStack(spacing: 4) {
        TextField("", value: value, format: .number)
          .textFieldStyle(.roundedBorder)
          .multilineTextAlignment(.trailing)
          .frame(width: 56)
          .onChange(of: value.wrappedValue) { _, newValue in
            if newValue < 1 {
              value.wrappedValue = 1
            } else if newValue > maximum {
              value.wrappedValue = maximum
            }
          }
          .onKeyPress(.upArrow) {
            value.wrappedValue = min(maximum, value.wrappedValue + 1)
            return .handled
          }
          .onKeyPress(.downArrow) {
            value.wrappedValue = max(1, value.wrappedValue - 1)
            return .handled
          }

        Stepper("", value: value, in: 1...maximum)
          .labelsHidden()
          .focusable(false)
      }
      .controlSize(.small)
    }
  }
}
