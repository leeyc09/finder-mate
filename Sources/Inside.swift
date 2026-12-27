import AppKit

/// The part that runs inside Finder (see inside/): puts it there once each time Finder starts, and passes on what the menu asks.
final class Inside {
    static let addition = "/Library/ScriptingAdditions/FinderMate.osax"
    private(set) var isIn = false, note = ""
    var isWanted = true
    private var entered: Date?, falls = 0      // Finder gone within a minute of our coming in, twice: stay out
    private let center = DistributedNotificationCenter.default()
    var isInstalled: Bool { FileManager.default.fileExists(atPath: Inside.addition) }
    /// Basic mode: nothing goes into Finder, so macOS keeps all its protection. Chosen (install.sh --basic), or the only way on this Mac.
    static func basic(chosen: Bool, installed: Bool, protected: Bool) -> Bool { chosen || !installed || protected }
    var isBasic: Bool { Inside.basic(chosen: UserDefaults.standard.bool(forKey: "basic"), installed: isInstalled, protected: Inside.protected) }
    /// System Integrity Protection is fully on. It changes only in Recovery, so once is enough.
    private static let protected: Bool = {
        guard let f = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "csr_get_active_config") else { return false }
        var c: UInt32 = 0
        return unsafeBitCast(f, to: (@convention(c) (UnsafeMutablePointer<UInt32>) -> Int32).self)(&c) == 0 && c == 0
    }()

    var settings: () -> String = { "{}" }, onAsk: (String) -> Void = { _ in }
    func sendSettings() { send("local.findermate.payload", settings()) }
    /// Files were cut, and the clipboard's count is now this: the menu inside Finder offers to move them. -1 when no longer.
    func live(_ n: Int) { send("local.findermate.payload", "live:\(n)") }
    var state: String {
        if isBasic { return tr("status.basic") }
        if isIn { return tr("status.on") }
        if !isWanted { return tr("status.off") }
        if Finder.totalFinderOn { return tr("status.totalfinder") }
        if note.isEmpty { return tr("status.waiting") }
        if note == Inside.crashed { return tr("status.crashed") }
        if note.hasPrefix("refused: not tested") { return tr("status.untested", note.split(separator: " ").last.map(String.init) ?? "") }
        if note == "refused: signature" { return tr("status.signature") }
        if note == "failed: no permission" { return tr("status.permission") }
        return note
    }
    private static let crashed = "stopped: Finder went twice"

    func start() {
        center.addObserver(forName: .init("local.findermate.ask"), object: nil, queue: .main) { [weak self] n in if let s = n.object as? String { self?.onAsk(s) } }
        center.addObserver(forName: .init("local.findermate.inside"), object: nil, queue: .main) { [weak self] n in guard self?.isBasic == false else { return }; self?.isIn = (n.object as? String) == "in"; if self?.isIn == true { self?.note = ""; self?.sendSettings(); self?.entered = Date() } }
        center.addObserver(forName: .init("local.findermate.reply"), object: nil, queue: .main) { [weak self] n in self?.heard(n.object as? String) }
        let w = NSWorkspace.shared.notificationCenter
        func app(_ n: Notification) -> String? { (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier }
        w.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] n in
            if app(n) == finderID { self?.enter(after: 2) }
            if app(n) == totalFinderID, self?.isIn == true { self?.send("local.findermate.command", "unload") }     // one tab strip is enough
        }
        w.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] n in if app(n) == finderID { self?.finderWent() } }
        if isBasic { send("local.findermate.command", "unload"); return }      // it may still be there from before
        send("local.findermate.payload", "hello"); enter(after: 1)
    }
    func set(_ on: Bool) { isWanted = on; falls = 0; if on { enter(after: 0) } else { send("local.findermate.command", "unload") } }
    private func finderWent() {
        if let e = entered, Date().timeIntervalSince(e) < 60 { falls += 1 } else { falls = 0 }
        isIn = false; entered = nil
        if falls >= 2 { note = Inside.crashed }
    }
    func visor() { send("local.findermate.payload", "visor") }
    func dual() { send("local.findermate.payload", "dual") }
    private func send(_ name: String, _ s: String) { center.postNotificationName(.init(name), object: s, userInfo: nil, deliverImmediately: true) }
    private func heard(_ s: String?) { if let s, s.hasPrefix("refused") || s.hasPrefix("failed") { note = s }; UserDefaults.standard.set(s, forKey: "lastAnswer") }

    private func enter(after t: Double, tries: Int = 3) {
        DispatchQueue.main.asyncAfter(deadline: .now() + t) { [self] in
            guard isWanted, !isBasic, falls < 2, !isIn, !Finder.totalFinderOn, let pid = Finder.running?.processIdentifier else { return }
            DispatchQueue.global().async {
                let to = NSAppleEventDescriptor(processIdentifier: pid)
                func ask(_ c: String, _ i: String, _ wait: Double) throws -> NSAppleEventDescriptor {
                    func code(_ s: String) -> UInt32 { s.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
                    return try NSAppleEventDescriptor(eventClass: code(c), eventID: code(i), targetDescriptor: to, returnID: -1, transactionID: 0).sendEvent(options: .waitForReply, timeout: wait)
                }
                _ = try? ask("ascr", "gdut", 10)                  // Finder reads its scripting additions
                var s: String?
                do { s = try ask("FMAT", "load", 60).paramDescriptor(forKeyword: 0x2D2D_2D2D)?.stringValue } catch { s = (error as NSError).code == -1743 ? "failed: no permission" : "failed: \((error as NSError).code)" }
                DispatchQueue.main.async {
                    self.heard(s ?? "failed: no answer")
                    if !self.isIn, tries > 1, s?.hasPrefix("refused") != true { self.enter(after: 8, tries: tries - 1) }
                }
            }
        }
    }
}
