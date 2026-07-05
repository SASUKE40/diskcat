import AppKit
import SwiftUI

struct PointerCursor: ViewModifier {
    func body(content: Content) -> some View {
        content.background(CursorTrackingView(cursor: .pointingHand))
    }
}

extension View {
    func pointerCursor() -> some View {
        modifier(PointerCursor())
    }
}

private struct CursorTrackingView: NSViewRepresentable {
    let cursor: NSCursor

    func makeNSView(context: Context) -> TrackingView {
        TrackingView(cursor: cursor)
    }

    func updateNSView(_ nsView: TrackingView, context: Context) {
        nsView.cursor = cursor
    }
}

private final class TrackingView: NSView {
    var cursor: NSCursor {
        didSet {
            resetCursorRects()
        }
    }

    init(cursor: NSCursor) {
        self.cursor = cursor
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: cursor)
    }
}
