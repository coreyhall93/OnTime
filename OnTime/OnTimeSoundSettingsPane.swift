import AppKit
import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

/// The one owner of settings-sound previews. Starting a preview stops the last one.
@MainActor
final class TonePreviewPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
  @Published private(set) var isPlaying = false

  /// Built-in tones only. The custom tone is rebuilt each time because its file can change.
  private(set) var cachedPlayers: [String: AVAudioPlayer] = [:]
  private var current: AVAudioPlayer?

  func play(toneRawValue: String, gain: Double) {
    stop()
    guard let player = player(for: toneRawValue) else { return }
    player.delegate = self
    player.volume = AudioDefaults.playerVolume(fromGain: gain)
    player.currentTime = 0
    current = player
    isPlaying = player.play()
  }

  func stop() {
    current?.stop()
    current?.currentTime = 0
    current = nil
    isPlaying = false
  }

  private func player(for toneRawValue: String) -> AVAudioPlayer? {
    if toneRawValue == CustomCompletionSound.toneRawValue {
      guard let url = CustomCompletionSound.resolvePlayableURL() else { return nil }
      return try? AVAudioPlayer(contentsOf: url)
    }
    if let cached = cachedPlayers[toneRawValue] { return cached }
    guard let url = Bundle.main.url(forResource: toneRawValue, withExtension: "wav"),
      let player = try? AVAudioPlayer(contentsOf: url)
    else { return nil }
    cachedPlayers[toneRawValue] = player
    return player
  }

  nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    Task { @MainActor in
      if self.current === player { self.stop() }
    }
  }
}

struct OnTimeSoundSettingsPane: View {
  @AppStorage(OnTimeSettingsKeys.tone) private var selectedTone = NotificationTone.default.rawValue
  @AppStorage(OnTimeSettingsKeys.repeatCount) private var repeatCount = NotificationRepeatOption
    .default.rawValue
  @AppStorage(OnTimeSettingsKeys.volume) private var toneVolume = AudioDefaults.focusSoundVolume
  @AppStorage(OnTimeSettingsKeys.windupVolume) private var windupVolume = AudioDefaults
    .focusSoundVolume
  @AppStorage(OnTimeSettingsKeys.tickingVolume) private var tickingVolume = AudioDefaults
    .focusSoundVolume
  @AppStorage(OnTimeSettingsKeys.focusAudioPomodoroWork) private var focusAudioPomodoroWork =
    AudioDefaults.focusAudioPomodoroWork
  @AppStorage(OnTimeSettingsKeys.focusAudioCountdown) private var focusAudioCountdown =
    AudioDefaults.focusAudioCountdown
  @AppStorage(OnTimeSettingsKeys.focusAudioStopwatch) private var focusAudioStopwatch =
    AudioDefaults.focusAudioStopwatch

  @StateObject private var preview = TonePreviewPlayer()
  @State private var hasCustomTone = CustomCompletionSound.hasInstalledCustom()
  @State private var customToneLabel = CustomCompletionSound.displayName()
  @State private var isImporting = false
  @State private var importFailed = false
  @State private var bounce = 0
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private static let importTypes: [UTType] = {
    var types: [UTType] = [.wav, .aiff, .mp3, .mpeg4Audio]
    types += ["caf", "aif"].compactMap { UTType(filenameExtension: $0) }
    return types
  }()

  var body: some View {
    Form {
      Section("Completion") {
        LabeledContent("Notification tone") {
          HStack(spacing: 8) {
            Picker("Notification tone", selection: toneSelection) {
              ForEach(NotificationTone.allCases) { tone in
                Text(tone.displayName).tag(tone.rawValue)
              }
              if hasCustomTone {
                Text(customToneLabel).tag(CustomCompletionSound.toneRawValue)
              }
            }
            .labelsHidden()
            .fixedSize()
            playButton
          }
        }

        LabeledContent("Custom sound") {
          HStack {
            Button("Add custom sound…") { isImporting = true }
            if hasCustomTone {
              Button("Remove custom sound", role: .destructive, action: removeCustomSound)
            }
          }
        }

        Picker("Play tone", selection: $repeatCount) {
          ForEach(NotificationRepeatOption.allCases) { option in
            Text(option.displayName).tag(option.rawValue)
          }
        }

        volumeRow("Tone volume", volume: $toneVolume) { playPreview(selectedTone) }
      }

      Section {
        Toggle(isOn: $focusAudioPomodoroWork) {
          SettingsRowLabel(
            title: "Pomodoro work", subtitle: "Windup and ticking during work intervals.")
        }
        Toggle("Countdown", isOn: $focusAudioCountdown)
        Toggle(isOn: $focusAudioStopwatch) {
          SettingsRowLabel(
            title: "Stopwatch", subtitle: "Completion still uses the notification tone above.")
        }
        volumeRow("Windup", volume: $windupVolume)
        volumeRow("Ticking", volume: $tickingVolume)
      } header: {
        Text("Focus audio")
      } footer: {
        Text("Volume sliders run from 0% (mute) to 100%. The default is 50%.")
      }
    }
    .formStyle(.grouped)
    .fileImporter(isPresented: $isImporting, allowedContentTypes: Self.importTypes) { result in
      if case .success(let url) = result { addCustomSound(from: url) }
    }
    .alert("Couldn’t add that sound", isPresented: $importFailed) {
      Button("OK", role: .cancel) {}
    } message: {
      Text("Choose a playable WAV, AIFF, MP3, M4A, or CAF file.")
    }
    .onAppear {
      AudioDefaults.migrateNotificationVolumeIfNeeded()
      refreshCustomToneState()
      let recovered = CustomCompletionSound.recoverSelectionIfNeeded()
      if selectedTone != recovered { selectedTone = recovered }
    }
    .onDisappear { preview.stop() }
    .onReceive(
      NotificationCenter.default.publisher(
        for: SettingsWindowController.settingsWillCloseNotification)
    ) { _ in
      preview.stop()
    }
  }

  private var playButton: some View {
    Button {
      if preview.isPlaying { preview.stop() } else { playPreview(selectedTone) }
    } label: {
      Image(systemName: preview.isPlaying ? "stop.fill" : "play.fill")
        .symbolEffect(.bounce, value: bounce)
        .font(.system(size: 10, weight: .bold))
        .foregroundStyle(.white)
        .frame(width: 22, height: 22)
        .background(Color.accentColor, in: Circle())
    }
    .buttonStyle(.plain)
    .help(preview.isPlaying ? "Stop preview" : "Preview tone")
    .accessibilityLabel(preview.isPlaying ? "Stop preview" : "Preview tone")
    .onChange(of: preview.isPlaying) { _, playing in
      if playing && !reduceMotion { bounce += 1 }
    }
  }

  /// Only the user changing the picker previews a tone; programmatic changes stay silent.
  private var toneSelection: Binding<String> {
    Binding(
      get: { selectedTone },
      set: { newValue in
        selectedTone = newValue
        if let tone = NotificationTone(rawValue: newValue) {
          CustomCompletionSound.rememberBuiltIn(tone)
        }
        playPreview(newValue)
      }
    )
  }

  /// Double-click resets to 50%. The `onRelease` preview fires when the drag ends, not on every tick.
  private func volumeRow(
    _ title: String,
    volume: Binding<Double>,
    onRelease: (() -> Void)? = nil
  ) -> some View {
    LabeledContent(title) {
      HStack(spacing: 8) {
        Slider(
          value: volume,
          in: 0...AudioDefaults.focusSoundVolumeMax,
          label: { Text(title) },
          minimumValueLabel: { Image(systemName: "speaker.fill") },
          maximumValueLabel: { Image(systemName: "speaker.wave.3.fill") },
          onEditingChanged: { editing in
            if !editing { onRelease?() }
          }
        )
        .labelsHidden()
        .foregroundStyle(.secondary)
        .frame(width: 200)
        .simultaneousGesture(
          TapGesture(count: 2).onEnded {
            volume.wrappedValue = AudioDefaults.focusSoundVolume
            onRelease?()
          }
        )
        Text("\(AudioDefaults.percent(fromGain: volume.wrappedValue))%")
          .font(.caption.monospacedDigit())
          .foregroundStyle(.secondary)
          .frame(width: 40, alignment: .trailing)
      }
    }
    .help("Double-click the slider to reset to 50%.")
  }

  private func addCustomSound(from url: URL) {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }

    if let tone = NotificationTone(rawValue: selectedTone) {
      CustomCompletionSound.rememberBuiltIn(tone)
    }
    do {
      _ = try CustomCompletionSound.install(from: url)
      refreshCustomToneState()
      selectedTone = CustomCompletionSound.toneRawValue
      playPreview(selectedTone)
    } catch {
      importFailed = true
    }
  }

  private func removeCustomSound() {
    CustomCompletionSound.clear()
    refreshCustomToneState()
    selectedTone = CustomCompletionSound.fallbackBuiltIn().rawValue
    playPreview(selectedTone)
  }

  private func refreshCustomToneState() {
    hasCustomTone = CustomCompletionSound.hasInstalledCustom()
    customToneLabel = CustomCompletionSound.displayName()
  }

  private func playPreview(_ toneRawValue: String) {
    preview.play(toneRawValue: toneRawValue, gain: toneVolume)
  }
}
