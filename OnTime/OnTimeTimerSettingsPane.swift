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
      Section {
        PomodoroCycleStrip(
          work: pomodoroWorkMinutes, shortBreak: pomodoroShortBreakMinutes,
          longBreak: pomodoroLongBreakMinutes, cycles: pomodoroCyclesPerSet,
          loops: pomodoroShouldLoop)
      }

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

/// One Pomodoro set drawn to scale: focus, short breaks, then the long break.
struct PomodoroCycleStrip: View {
  struct Segment: Equatable, Identifiable {
    enum Kind { case work, shortBreak, longBreak }
    let id: Int
    let kind: Kind
    let minutes: Int
  }

  /// Longer sets are cut here and end in an ellipsis so each segment stays visible.
  static let maxDrawnCycles = 6

  let work: Int
  let shortBreak: Int
  let longBreak: Int
  let cycles: Int
  let loops: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  static func segments(work: Int, shortBreak: Int, longBreak: Int, cycles: Int) -> [Segment] {
    let drawn = min(max(cycles, 1), maxDrawnCycles)
    var result: [Segment] = []
    for cycle in 1...drawn {
      result.append(Segment(id: result.count, kind: .work, minutes: work))
      if cycle < cycles {
        result.append(Segment(id: result.count, kind: .shortBreak, minutes: shortBreak))
      } else {
        result.append(Segment(id: result.count, kind: .longBreak, minutes: longBreak))
      }
    }
    return result
  }

  static func caption(work: Int, shortBreak: Int, longBreak: Int, cycles: Int, loops: Bool)
    -> String
  {
    let sequence =
      cycles > 1
      ? "\(cycles) × \(work) min focus, \(shortBreak) min breaks, then \(longBreak) min"
      : "1 × \(work) min focus, then \(longBreak) min"
    return loops ? sequence + ", on loop" : sequence
  }

  private var segments: [Segment] {
    Self.segments(work: work, shortBreak: shortBreak, longBreak: longBreak, cycles: cycles)
  }

  private func color(for kind: Segment.Kind) -> Color {
    switch kind {
    case .work: return OnTimeSettingsPane.pomodoro.tint
    case .shortBreak: return .green
    case .longBreak: return .blue
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 3) {
        GeometryReader { proxy in
          let gap: CGFloat = 3
          let total = CGFloat(segments.reduce(0) { $0 + $1.minutes })
          let usable = proxy.size.width - gap * CGFloat(segments.count - 1)
          HStack(spacing: gap) {
            ForEach(segments) { segment in
              RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(color(for: segment.kind))
                .frame(width: max(4, usable * CGFloat(segment.minutes) / max(total, 1)))
            }
          }
        }
        if cycles > Self.maxDrawnCycles {
          Text("…").foregroundStyle(.secondary)
        }
      }
      .frame(height: 20)
      .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: segments)

      Text(
        Self.caption(
          work: work, shortBreak: shortBreak, longBreak: longBreak, cycles: cycles, loops: loops)
      )
      .font(.callout)
      .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
    .padding(.vertical, 4)
  }
}
