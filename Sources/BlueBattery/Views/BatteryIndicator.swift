import SwiftUI

struct BatteryIndicator: View {
    let level: Int?
    var showsProgress = true
    var showsSymbol = true

    static func color(for level: Int?) -> Color {
        guard let level else { return .secondary }
        switch level {
        case ...20: return .red
        case ...50: return .orange
        default: return .green
        }
    }

    static func symbolName(for level: Int?) -> String {
        guard let level else { return "battery.0" }
        switch level {
        case ...25: return "battery.25"
        case ...50: return "battery.50"
        case ...75: return "battery.75"
        default: return "battery.100"
        }
    }

    private var color: Color {
        Self.color(for: level)
    }

    var body: some View {
        HStack(spacing: showsProgress ? 8 : 5) {
            if showsSymbol {
                Image(systemName: Self.symbolName(for: level))
                    .foregroundStyle(color)
                    .frame(width: showsProgress ? 24 : 20)
            }
            if let level {
                if showsProgress {
                    ProgressView(value: Double(level), total: 100)
                        .tint(color)
                        .frame(width: 68)
                }
                Text("\(level)%")
                    .foregroundStyle(color)
                    .monospacedDigit()
                    .frame(width: showsProgress ? 42 : 34, alignment: .trailing)
            } else {
                Text(showsProgress ? "未提供电量" : "未提供")
                    .foregroundStyle(.secondary)
            }
        }
        .font(showsProgress ? .callout : .caption)
        .accessibilityLabel(level.map { "电量 \($0)%" } ?? "未提供电量")
    }
}
