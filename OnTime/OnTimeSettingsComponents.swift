import SwiftUI

/// Row label with an optional secondary line, for `Toggle`, `Picker` and `LabeledContent`.
struct SettingsRowLabel: View {
  let title: String
  var subtitle: String? = nil

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(title)
      if let subtitle {
        Text(subtitle)
          .font(.caption)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}

struct SettingsErrorText: View {
  let message: String

  var body: some View {
    Text(message)
      .font(.caption)
      .foregroundStyle(.red)
      .fixedSize(horizontal: false, vertical: true)
  }
}
