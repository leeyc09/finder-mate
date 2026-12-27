import AppKit

/// The Visor of basic mode: a Finder window of its own at the bottom of the screen, opened and closed from outside.
final class OuterVisor {
    private let work = DispatchQueue(label: "visor")
    private var window: Element?, folder: String?, before: NSRunningApplication?

    /// The lower part of the screen, measured from the top left as Accessibility does.
    static func area(_ screen: CGRect, percent: Double) -> CGRect {
        let h = (screen.height * min(max(percent, 25), 90) / 100).rounded()
        return CGRect(x: screen.minX, y: screen.maxY - h, width: screen.width, height: h)
    }
    static func opening(_ r: CGRect, at folder: String?) -> String {
        let to = folder.map { " to (POSIX file \"" + $0.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\" as alias)" } ?? ""
        return "tell application \"Finder\"\nset w to make new Finder window\(to)\nset bounds of w to {\(Int(r.minX)), \(Int(r.minY)), \(Int(r.maxX)), \(Int(r.maxY))}\nend tell"
    }
    func toggle(_ area: CGRect) {
        let front = NSWorkspace.shared.frontmostApplication
        work.async { [self] in
            if let w = window, w.alive {
                if front?.bundleIdentifier == finderID, let f = Finder.app?.child(kAXFocusedWindowAttribute), same(f, w) { hide(back: true) }
                else { keep(front); w.frame = area; w.raise(); show() }
                return
            }
            keep(front)
            let had = Finder.windows
            if Finder.script(Self.opening(area, at: folder)) == nil, folder == nil || Finder.script(Self.opening(area, at: nil)) == nil { NSSound.beep(); return }   // the folder may be gone
            for _ in 0..<20 {
                if let w = Finder.windows.first(where: { x in !had.contains { same($0, x) } }) { window = w; w.frame = area; w.raise(); show(); return }
                usleep(50_000)
            }
        }
    }
    /// Another app came to the front.
    func left() { work.async { self.hide(back: false) } }

    private func keep(_ front: NSRunningApplication?) { before = front?.bundleIdentifier == finderID ? nil : front }
    private func show() { DispatchQueue.main.async { Finder.running?.activate() } }
    private func hide(back: Bool) {
        guard let w = window, w.alive else { return }
        if back, let f = Finder.script("tell application \"Finder\" to POSIX path of (target of front Finder window as alias)") { folder = f }
        w.child(kAXCloseButtonAttribute)?.press(); window = nil
        if back, let b = before, !b.isTerminated { DispatchQueue.main.async { b.activate() } }
    }
}
