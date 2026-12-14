import AppKit
import SwiftUI

final class RoundedPanelView: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        DispatchQueue.main.async { [weak self] in
            self?.configureWindow()
        }
    }

    override func viewWillDraw() {
        configureWindow()
        super.viewWillDraw()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        configureWindow()
    }

    func configureWindow() {
        guard let window else { return }
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true

        guard let contentView = window.contentView else { return }
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        contentView.layer?.cornerRadius = 18
        contentView.layer?.masksToBounds = true

        if let frameView = contentView.superview {
            frameView.wantsLayer = true
            frameView.layer?.backgroundColor = NSColor.clear.cgColor
            frameView.layer?.masksToBounds = false
        }
    }
}

struct RoundedPanelBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> RoundedPanelView {
        RoundedPanelView()
    }

    func updateNSView(_ nsView: RoundedPanelView, context: Context) {
        DispatchQueue.main.async {
            nsView.configureWindow()
        }
    }
}
