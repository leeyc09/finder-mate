import AppKit
import Carbon.HIToolbox
import ServiceManagement

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let input = Input(), dual = DualMode(), outer = OuterVisor(), inside = Inside(), updates = Updates(), report = Report(), store = UserDefaults.standard
    let quiet = CommandLine.arguments.contains("--no-prompt")

    func applicationDidFinishLaunching(_ n: Notification) {
        if let e = elder {      // show its settings and leave, before anything asks for a permission
            guard let u = e.bundleURL else { exit(0) }
            NSWorkspace.shared.openApplication(at: u, configuration: .init()) { _, _ in exit(0) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { exit(0) }; return
        }
        store.register(defaults: Setting.usual)
        inside.isWanted = store.bool(forKey: "inside"); inside.settings = { [store] in Setting.forInside(store) }; inside.onAsk = { [self] in asked($0) }; inside.start()
        input.onCut = { [self] in inside.live($0); tellMenu() }
        watching = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: store, queue: .main) { [self] _ in changed() }; input.dualIsInside = { [self] in inside.isIn }
        item.button?.image = NSImage(systemSymbolName: "rectangle.split.2x1", accessibilityDescription: "Finder Mate")
        let m = NSMenu(); m.delegate = self; m.autoenablesItems = false; item.menu = m
        input.onDual = { [self] in toggleDual() }
        updates.start(); report.start(inside) { [store] in store.bool(forKey: "context") }
        load()
        if !quiet { AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary) }
        connect()
    }
    private let settings = SettingsWindow()
    private var watching: Any?, last = ""
    /// A full menu bar has no room for the icon, so opening the app again shows the settings.
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openSettings()
        return false
    }
    @objc func openUpdate() { updates.open() }
    @objc func openSettings() { settings.show(self) }
    func reword() { settings.reword(self); changed() }
    /// Called for every change of any setting; does only what changed.
    private func changed() {
        let now = Setting.forInside(store) + "\(store.bool(forKey: "cut")) \(store.bool(forKey: "inside")) \(store.bool(forKey: "visor")) \(store.integer(forKey: "visorKey")) \(store.integer(forKey: "visorMods"))"
        guard now != last else { return }; last = now
        load(); inside.sendSettings(); if inside.isWanted != store.bool(forKey: "inside") { inside.set(store.bool(forKey: "inside")) }
    }
    /// The menu of the right button, inside Finder, had something copied: "cut:<count>" or "path:<style>:<count>".
    private func asked(_ s: String) {
        let p = s.split(separator: ":").map(String.init), board = NSPasteboard.general
        if p[0] == "menu" { tellMenu(); return }
        if p[0] == "here" { report.heardMenu(); return }
        guard var n = p.last.flatMap(Int.init), n == board.changeCount else { return }
        if let list = board.string(forType: .init("local.findermate.files")) {      // from the extension, which cannot put files there itself
            let files = list.split(separator: "\n").compactMap { URL(string: String($0)) }.filter(\.isFileURL)
            board.clearContents(); guard !files.isEmpty, board.writeObjects(files as [NSURL]) else { return }
            n = board.changeCount
        }
        if p[0] == "cut" { input.cutElsewhere(n); tellMenu() }
        if p[0] == "move", input.cut.isLive(n), AXIsProcessTrusted() {      // once the menu is gone and Finder has the keys again
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [input] in if Finder.isFront, input.cut.isLive(NSPasteboard.general.changeCount) { input.moveCut() } }
        }
        if p[0] == "path", p.count == 3, let style = PathStyle(rawValue: p[1]), let files = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !files.isEmpty {
            board.clearContents(); board.setString(files.map { style.format($0.path) }.joined(separator: "\n"), forType: .string)
        }
    }
    /// Tells the Finder extension of basic mode (menu/) whether to show its menu. Full mode has a menu of its own.
    private func tellMenu() {
        let on = inside.isBasic && store.bool(forKey: "context")
        DistributedNotificationCenter.default().postNotificationName(.init("local.findermate.menu"), object: "\(on ? 1 : 0):\(input.cutCount):\(Words.code)", userInfo: nil, deliverImmediately: true)
    }
    func pauseVisorKey(_ on: Bool) { visorKey(!on && store.bool(forKey: "visor")) }
    /// Works in any app. Usually ⌃⌥V. Up to 0.2 it was ⌃⌥`.
    private var hotKey: EventHotKeyRef?, handler: EventHandlerRef?
    private func visorKey(_ on: Bool) {
        if let k = hotKey { UnregisterEventHotKey(k); hotKey = nil }
        guard on else { return }
        if handler == nil {
            var t = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, me in
                let a = Unmanaged<App>.fromOpaque(me!).takeUnretainedValue(); DispatchQueue.main.async { a.visor() }; return noErr
            }, 1, &t, Unmanaged.passUnretained(self).toOpaque(), &handler)
        }
        RegisterEventHotKey(UInt32(store.integer(forKey: "visorKey")), UInt32(store.integer(forKey: "visorMods")), EventHotKeyID(signature: 0x464D_5653, id: 1), GetApplicationEventTarget(), 0, &hotKey)
    }
    @objc func visor() {
        if inside.isIn { inside.visor(); return }
        guard inside.isBasic, AXIsProcessTrusted(), !Finder.totalFinderOn, let first = NSScreen.screens.first else { NSSound.beep(); return }
        let s = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? first
        outer.toggle(OuterVisor.area(flip(s.visibleFrame, first.frame.maxY), percent: store.double(forKey: "visorHeight")))
    }
    func load() { tellMenu(); visorKey(store.bool(forKey: "visor")); input.dualOn = store.bool(forKey: "dual"); input.cutOn = store.bool(forKey: "cut") }
    /// Tries again each time Finder comes to the front, so it starts working once the permission is given.
    func connect() {
        let c = NSWorkspace.shared.notificationCenter
        c.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [self] n in
            let isFinder = (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == finderID
            input.follow(finderInFront: isFinder); if !isFinder, inside.isBasic, store.bool(forKey: "visorAway") { outer.left() }
        }
        input.follow(finderInFront: Finder.isFront)
    }
    /// Another copy that was here first. Two would both answer the same keys, and macOS mixes up their permissions.
    private var elder: NSRunningApplication? {
        let me = NSRunningApplication.current
        return NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").first {
            guard $0.processIdentifier != me.processIdentifier, !$0.isTerminated else { return false }
            guard let a = $0.launchDate, let b = me.launchDate, a != b else { return $0.processIdentifier < me.processIdentifier }
            return a < b
        }
    }

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        func add(_ t: String, _ s: Selector?, on: Bool = false, key: String = "", obj: Any? = nil, enabled: Bool = true, to: NSMenu? = nil) {
            let i = NSMenuItem(title: t, action: s, keyEquivalent: key)
            i.target = self; i.state = on ? .on : .off; i.representedObject = obj; i.isEnabled = enabled; (to ?? m).addItem(i)
        }
        let ok = AXIsProcessTrusted(), tf = Finder.totalFinderOn
        if let v = updates.newer { add(tr("update.get", v), #selector(openUpdate)); m.addItem(.separator()) }
        if !ok { add(tr("menu.ax"), #selector(openPrivacy)); m.addItem(.separator()) }
        if tf { add(tr("menu.totalfinder"), nil, enabled: false); m.addItem(.separator()) }
        if !inside.isBasic, !inside.note.isEmpty { add(tr("menu.failed", inside.state), nil, enabled: false); m.addItem(.separator()) }
        add(!inside.isIn && dual.isOn ? tr("menu.dual.off") : tr("menu.dual"), #selector(toggleDual), key: "u", enabled: ok && !tf)
        add(tr("menu.visor"), #selector(visor), enabled: inside.isIn || inside.isBasic && ok && !tf)
        add(tr("menu.hidden"), #selector(hidden), enabled: ok)
        let sub = NSMenu(); sub.autoenablesItems = false
        for (s, t) in zip(PathStyle.allCases, ["posix", "url", "hfs", "windows", "name"].map { tr("path." + $0) }) { add(t, #selector(copyPath(_:)), obj: s.rawValue, enabled: ok, to: sub) }
        let c = NSMenuItem(title: tr("path.copy"), action: nil, keyEquivalent: ""); c.submenu = sub; m.addItem(c)
        m.addItem(.separator())
        add(tr("menu.settings"), #selector(openSettings), key: ",")
        m.addItem(.separator())
        add(tr("menu.quit"), #selector(NSApplication.terminate(_:)))
        m.items.last?.target = NSApp
    }

    @objc func toggleDual() {
        if inside.isIn { Finder.running?.activate(); inside.dual(); return }
        let h = NSScreen.screens.first?.frame.maxY ?? 0
        dual.toggle(screens: NSScreen.screens.map { (flip($0.frame, h), flip($0.visibleFrame, h)) })
    }
    @objc func hidden() {
        Finder.running?.activate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { if Finder.isFront { Input.send(47, [.maskCommand, .maskShift]) } }
    }
    @objc func copyPath(_ i: NSMenuItem) {
        guard let s = (i.representedObject as? String).flatMap(PathStyle.init) else { return }
        func put(_ p: [String]) {
            guard !p.isEmpty else { NSSound.beep(); return }
            NSPasteboard.general.clearContents(); NSPasteboard.general.setString(p.map(s.format).joined(separator: "\n"), forType: .string)
        }
        Finder.running?.activate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [self] in
            guard Finder.isFront else { NSSound.beep(); return }
            input.copyFiles { files, _ in
                if !files.isEmpty { put(files.map(\.path)); return }
                DispatchQueue.global().async { let f = Finder.folder(); DispatchQueue.main.async { put(f.map { [$0] } ?? []) } }
            }
        }
    }
    @objc func login() { let s = SMAppService.mainApp; do { if s.status == .enabled { try s.unregister() } else { try s.register() } } catch { NSSound.beep() } }
    @objc func openPrivacy() { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!) }
}

func logicTest() -> Int32 {
    var bad: Int32 = 0, n = 0
    func eq<T: Equatable>(_ a: T, _ b: T, _ what: String) { n += 1; if a != b { bad += 1; print("FAIL \(what): \(a) is not \(b)") } }
    eq(Inside.basic(chosen: false, installed: true, protected: false), false, "full mode when nothing is in the way")
    eq(Inside.basic(chosen: true, installed: true, protected: false), true, "basic mode when chosen")
    eq(Inside.basic(chosen: false, installed: false, protected: false), true, "basic mode without the add-on")
    eq(Report.menu(basic: true, wanted: true, enabled: true, answered: true), "on", "the menu answers"); eq(Report.menu(basic: true, wanted: true, enabled: true, answered: false), "silent", "the menu is on but blocked")
    eq(Report.menu(basic: true, wanted: true, enabled: false, answered: false), "off", "the menu is not turned on"); eq(Report.menu(basic: true, wanted: false, enabled: true, answered: true), "unused", "the menu is not wanted")
    eq(Report.menu(basic: false, wanted: true, enabled: false, answered: false), "unused", "full mode has its own menu")
    let screen = CGRect(x: 0, y: 39, width: 1800, height: 1130)
    eq(OuterVisor.area(screen, percent: 50), CGRect(x: 0, y: 604, width: 1800, height: 565), "the Visor is the lower part")
    eq(OuterVisor.area(screen, percent: 5).height, 283, "the Visor is never too low"); eq(OuterVisor.area(screen, percent: 50).maxY, screen.maxY, "the Visor ends where the screen does")
    eq(OuterVisor.opening(screen, at: "/a\"b\\c").contains("POSIX file \"/a\\\"b\\\\c\""), true, "a quote in a folder name stays a name")
    eq(Inside.basic(chosen: false, installed: true, protected: true), true, "basic mode when SIP is on")
    eq(PathStyle.posix.format("/tmp/한 글.txt"), "/tmp/한 글.txt", "path")
    eq(PathStyle.url.format("/Users/a b.txt"), "file:///Users/a%20b.txt", "url")
    eq(PathStyle.url.format("/\u{1112}\u{1161}\u{11AB}"), "file:///%ED%95%9C", "whole syllables")
    eq(PathStyle.windows.format("/Users/a/b.txt"), "\\Users\\a\\b.txt", "windows")
    eq(PathStyle.windows.format("/Volumes/Share/x"), "\\\\Share\\x", "share")
    eq(PathStyle.name.format("/Users/a/b.txt"), "b.txt", "name")
    eq(PathStyle.hfs.format("/Users/a").hasSuffix(":Users:a"), true, "hfs")
    let (a, b) = halves(CGRect(x: 10, y: 5, width: 101, height: 50))
    eq(a.maxX, b.minX, "halves meet"); eq(b.maxX, 111, "halves fill"); eq(a.height, 50, "height")
    eq(flip(CGRect(x: 0, y: 70, width: 100, height: 900), 1000), CGRect(x: 0, y: 30, width: 100, height: 900), "flip")
    var c = Cut(); eq(c.isLive(3), false, "no cut"); c.mark(3); eq(c.isLive(3), true, "cut"); eq(c.isLive(4), false, "clipboard changed"); c.clear(); eq(c.isLive(3), false, "cleared")
    eq(classify(code: 32, flags: .maskCommand), .dual, "cmd U"); eq(classify(code: 7, flags: [.maskCommand, .maskShift]), .other, "shift cmd X")
    eq(classify(code: 9, flags: [.maskCommand, .maskAlternate]), .other, "opt cmd V"); eq(classify(code: 9, flags: [.maskCommand, .maskAlphaShift]), .paste, "caps lock")
    let en = Words.table("en"); eq(en.count > 50, true, "English words")
    for c in Words.all {
        let t = Words.table(c); eq(Set(t.keys), Set(en.keys), "keys of \(c)"); eq(t.values.contains(""), false, "empty words of \(c)")
        for (k, v) in en { eq(t[k]?.contains("%@"), v.contains("%@"), "place in \(k) of \(c)") }
        eq(Bundle.main.url(forResource: "InfoPlist", withExtension: "strings", subdirectory: nil, localization: c) != nil, true, "permission text of \(c)")
    }
    func said(_ t: String, _ mine: String, _ s: Int = 200) -> Updates.Answer { Updates.read(Data("{\"tag_name\":\"\(t)\"}".utf8), status: s, mine: mine) }
    eq(said("v0.2", "0.1"), .newer("0.2"), "newer"); eq(said("v0.10", "0.9"), .newer("0.10"), "ten is after nine"); eq(said("0.1.1", "0.1"), .newer("0.1.1"), "a third number")
    eq(said("v0.1", "0.1"), .current, "same"); eq(said("v0.1.0", "0.1"), .current, "same with a nought"); eq(said("v0.1", "0.2"), .current, "older")
    eq(said("nightly", "0.1"), .failed, "no version"); eq(said("v1..2", "0.1"), .failed, "half a version"); eq(said("v0.2", "0.1", 500), .failed, "server error"); eq(said("", "0.1", 404), .current, "no release")
    eq(Updates.read(Data("<html>".utf8), status: 200, mine: "0.1"), .failed, "not JSON"); eq(Updates.read(nil, status: 0, mine: "0.1"), .failed, "no network"); eq(Updates.numbers(Updates.mine) != nil, true, "own version")
    eq(Words.best(for: ["ko-KR"]), "ko", "Korean"); eq(Words.best(for: ["es-419", "en-US"]), "es", "Spanish of Latin America"); eq(Words.best(for: ["zh-Hant-TW"]), "zh-Hans", "Chinese")
    eq(Words.best(for: ["fr-FR", "ja-JP"]), "ja", "second choice"); eq(Words.best(for: ["fr-FR"]), "en", "anybody else")
    print("\(n) checks, \(bad) failed"); return bad == 0 ? 0 : 1
}

if CommandLine.arguments.contains("--logictest") { exit(logicTest()) }
if CommandLine.arguments.contains("--status") { exit(Report.printed()) }
NSApplication.shared.setActivationPolicy(.accessory)       // before App(), whose menu bar item needs it
let delegate = App()
NSApp.delegate = delegate
NSApp.run()
