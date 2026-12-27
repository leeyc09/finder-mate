import AppKit

/// Two Finder windows side by side; the same key puts them back.
final class DualMode {
    private struct Pair { let left, right: Element; let leftWas, rightWas: CGRect; let opened: Bool }
    private var pair: Pair?
    let work = DispatchQueue(label: "dual")
    var isOn: Bool { work.sync { pair.map { $0.left.alive && $0.right.alive } ?? false } }

    func toggle(screens: [(frame: CGRect, visible: CGRect)]) { work.async { self.run(screens) } }

    private func run(_ screens: [(frame: CGRect, visible: CGRect)]) {
        if let p = pair {
            pair = nil
            if p.left.alive && p.right.alive {
                if p.opened { p.right.child(kAXCloseButtonAttribute)?.press() } else { p.right.frame = p.rightWas }
                p.left.frame = p.leftWas; p.left.raise(); return
            }
            if p.left.alive { p.left.frame = p.leftWas; p.left.raise(); return }        // one was closed: put the other back
            if p.right.alive { p.right.frame = p.rightWas; p.right.raise(); return }
        }
        guard let app = Finder.app else { return }
        let all = Finder.windows
        guard let left = app.child(kAXFocusedWindowAttribute).flatMap({ f in all.first { same($0, f) } }) ?? all.first else { return }
        let was = left.frame
        var right = all.first { !same($0, left) }, opened = false
        if right == nil {
            _ = Finder.script("tell application \"Finder\"\nset here to target of front Finder window\nmake new Finder window to here\nend tell")
            for n in 0..<40 {       // without the permission for scripts, the same as pressing Command N
                right = Finder.windows.first { !same($0, left) }; if right != nil { break }
                if n == 10, Finder.isFront { Input.send(45, .maskCommand) }
                usleep(50_000)
            }
            opened = true
        }
        guard let r = right else { return }
        let mid = CGPoint(x: was.midX, y: was.midY)
        guard let area = (screens.first { $0.frame.contains(mid) } ?? screens.first)?.visible else { return }
        pair = Pair(left: left, right: r, leftWas: was, rightWas: opened ? was : r.frame, opened: opened)
        let (a, b) = halves(area)
        left.frame = a; r.frame = b; r.raise(); left.raise()
    }
}

/// Sees keys before Finder does.
final class Input {
    static let mark: Int64 = 0x464D_4154          // on the keys this app sends, so that it does not answer itself
    private var tap: CFMachPort?, source: CFRunLoopSource?, breaks = 0, watch: Timer?
    private(set) var cut = Cut()
    var dualOn = true, cutOn = true
    var onCut: (Int) -> Void = { _ in }
    var onDual: () -> Void = {}, dualIsInside: () -> Bool = { false }

    /// Listens only while Finder is in front. When somebody takes the Accessibility permission away from an app that is
    /// listening, macOS can block the keyboard and mouse of the whole Mac. That happens in System Settings, so by then this has let go.
    func follow(finderInFront: Bool) { breaks = 0; if finderInFront { _ = start() } else { stop() } }
    func stop() {
        guard let t = tap else { return }
        CGEvent.tapEnable(tap: t, enable: false); if let s = source { CFRunLoopRemoveSource(CFRunLoopGetMain(), s, .commonModes) }
        CFMachPortInvalidate(t); tap = nil; source = nil; watch?.invalidate(); watch = nil
    }
    /// macOS cut the connection: this was too slow, or is not allowed any more. Never just switch it on again. Let go, and ask for a new one a few times at most.
    private func broken() {
        stop(); breaks += 1; guard breaks <= 3 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [self] in if Finder.isFront { _ = start() } }
    }
    @discardableResult private func start() -> Bool {
        if tap != nil { return true }
        guard AXIsProcessTrusted() else { return false }
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        let me = Unmanaged.passUnretained(self).toOpaque()
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
              callback: { _, type, e, me in Unmanaged<Input>.fromOpaque(me!).takeUnretainedValue().handle(type, e) ? nil : Unmanaged.passUnretained(e) },
              userInfo: me) else { return false }
        tap = t; source = CFMachPortCreateRunLoopSource(nil, t, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
        // macOS does not always say that it cut the connection, so look
        let w = Timer(timeInterval: 1, repeats: true) { [self] _ in
            if !AXIsProcessTrusted() || !Finder.isFront { stop() } else if let t = tap, !CGEvent.tapIsEnabled(tap: t) { broken() }
        }
        RunLoop.main.add(w, forMode: .common); watch = w
        return true
    }

    /// True when the event is used up here.
    private func handle(_ type: CGEventType, _ e: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { DispatchQueue.main.async { if self.tap != nil { self.broken() } }; return false }
        guard e.getIntegerValueField(.eventSourceUserData) != Input.mark else { return false }
        let k = classify(code: e.getIntegerValueField(.keyboardEventKeycode), flags: e.flags)
        guard k != .other, Finder.isFront, !Finder.totalFinderOn else { return false }    // TotalFinder has these keys itself
        switch k {
        case .dual where !dualOn: return false
        case .dual where dualIsInside(): return false            // the part inside Finder takes the key itself
        case .dual: onDual(); return true
        case .cut where cutOn && !Finder.isTyping:
            cut.clear(); copyFiles { [self] files, stamp in if files.isEmpty { NSSound.beep() } else { cut.mark(stamp); onCut(stamp) } }
            return true
        case .paste where cutOn && cut.isLive(NSPasteboard.general.changeCount) && !Finder.isTyping:
            moveCut(); return true
        default: return false
        }
    }
    func cutElsewhere(_ stamp: Int) { cut.mark(stamp) }
    var cutCount: Int { cut.stamp ?? -1 }
    /// Finder's own Move Item Here.
    func moveCut() { cut.clear(); onCut(-1); Input.send(9, [.maskCommand, .maskAlternate]) }
    /// Has Finder copy what is selected and gives what it put on the clipboard: nothing when nothing is selected.
    /// Asking Finder by script instead would need a second permission, for automation.
    func copyFiles(_ done: @escaping ([URL], Int) -> Void) {
        let board = NSPasteboard.general, before = board.changeCount
        func look(_ tries: Int) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                let files = board.changeCount == before ? [] : board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
                if files.isEmpty && tries > 0 { look(tries - 1) } else { done(files, board.changeCount) }
            }
        }
        Input.send(8, .maskCommand); look(20)
    }
    static func send(_ key: CGKeyCode, _ flags: CGEventFlags) {
        for d in [true, false] {
            guard let e = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: d) else { continue }
            e.flags = flags; e.setIntegerValueField(.eventSourceUserData, value: mark); e.post(tap: .cghidEventTap)       // as if from the keyboard: Finder ignores Shift Command . sent any later
            usleep(15_000)
        }
    }
}
