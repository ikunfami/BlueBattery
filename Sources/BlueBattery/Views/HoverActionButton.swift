import SwiftUI

final class HoverActionState: ObservableObject {
    @Published var isHovered = false
}

struct HoverActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    @StateObject private var hoverState = HoverActionState()

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    hoverState.isHovered ? Color.black.opacity(0.07) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
        .onHover { hoverState.isHovered = $0 }
        .animation(.easeOut(duration: 0.12), value: hoverState.isHovered)
    }
}
