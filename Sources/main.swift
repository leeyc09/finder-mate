import AppKit
import Carbon.HIToolbox
import ServiceManagement

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let input = Input(), dual = DualMode(), inside = Inside(), store = UserDefaults.standard
    let quiet = CommandLine.arguments.contains("--no-prompt")

    func applicationDidFinishLaunching(_ n: Notification) {
        store.register(defaults: Setting.usual)
        inside.isWanted = store.bool(forKey: "inside"); inside.settings = { [store] in Setting.forInside(store) }; inside.onAsk = { [self] in asked($0) }; inside.start()
        input.onCut = { [self] in inside.live($0) }
        watching = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: store, queue: .main) { [self] _ in changed() }; input.dualIsInside = { [self] in inside.isIn }
        item.button?.image = NSImage(systemSymbolName: "rectangle.split.2x1", accessibilityDescription: "Finder Mate")
        let m = NSMenu(); m.delegate = self; m.autoenablesItems = false; item.menu = m
        input.onDual = { [self] in toggleDual() }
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
    @objc func openSettings() { settings.show(self) }
    /// Called for every change of any setting; does only what changed.
    private func changed() {
        let now = Setting.forInside(store) + "\(store.bool(forKey: "cut")) \(store.bool(forKey: "inside")) \(store.bool(forKey: "visor")) \(store.integer(forKey: "visorKey")) \(store.integer(forKey: "visorMods"))"
        guard now != last else { return }; last = now
        load(); inside.sendSettings(); if inside.isWanted != store.bool(forKey: "inside") { inside.set(store.bool(forKey: "inside")) }
    }
    /// The menu of the right button, inside Finder, had something copied: "cut:<count>" or "path:<style>:<count>".
    private func asked(_ s: String) {
        let p = s.split(separator: ":").map(String.init), board = NSPasteboard.general
        guard let n = p.last.flatMap(Int.init), n == board.changeCount else { return }
        if p[0] == "cut" { input.cutElsewhere(n) }
        if p[0] == "path", p.count == 3, let style = PathStyle(rawValue: p[1]), let files = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !files.isEmpty {
            board.clearContents(); board.setString(files.map { style.format($0.path) }.joined(separator: "\n"), forType: .string)
        }
    }
    func pauseVisorKey(_ on: Bool) { visorKey(!on && store.bool(forKey: "visor")) }
    /// Works in any app. Usually ⌃⌥`: ⌥` alone types a backtick on Korean keyboards.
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
    @objc func visor() { if inside.isIn { inside.visor() } else { NSSound.beep() } }
    func load() { visorKey(store.bool(forKey: "visor")); input.dualOn = store.bool(forKey: "dual"); input.cutOn = store.bool(forKey: "cut") }
    func connect() {        // keeps asking, so that it starts as soon as the permission is given
        if AXIsProcessTrusted(), input.start() { print("ready"); fflush(stdout); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.connect() }
    }

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        func add(_ t: String, _ s: Selector?, on: Bool = false, key: String = "", obj: Any? = nil, enabled: Bool = true, to: NSMenu? = nil) {
            let i = NSMenuItem(title: t, action: s, keyEquivalent: key)
            i.target = self; i.state = on ? .on : .off; i.representedObject = obj; i.isEnabled = enabled; (to ?? m).addItem(i)
        }
        let ok = AXIsProcessTrusted(), tf = Finder.totalFinderOn
        if !ok { add("손쉬운 사용 권한 켜기…", #selector(openPrivacy)); m.addItem(.separator()) }
        if tf { add("TotalFinder 실행 중: 단축키는 TotalFinder가 처리", nil, enabled: false); m.addItem(.separator()) }
        if !inside.note.isEmpty { add("탭 막대를 넣지 못함: " + inside.note, nil, enabled: false); m.addItem(.separator()) }
        add(!inside.isIn && dual.isOn ? "듀얼 모드 끄기" : "듀얼 모드", #selector(toggleDual), key: "u", enabled: ok && !tf)
        add("Visor (화면 아래 Finder)", #selector(visor), enabled: inside.isIn)
        add("숨김 파일 보기 전환", #selector(hidden), enabled: ok)
        let sub = NSMenu(); sub.autoenablesItems = false
        for (s, t) in zip(PathStyle.allCases, ["경로", "URL", "HFS 경로", "Windows 경로", "이름"]) { add(t, #selector(copyPath(_:)), obj: s.rawValue, enabled: ok, to: sub) }
        let c = NSMenuItem(title: "경로 복사", action: nil, keyEquivalent: ""); c.submenu = sub; m.addItem(c)
        m.addItem(.separator())
        add("설정…", #selector(openSettings), key: ",")
        m.addItem(.separator())
        add("Finder Mate 종료", #selector(NSApplication.terminate(_:)))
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
    print("\(n) checks, \(bad) failed"); return bad == 0 ? 0 : 1
}

if CommandLine.arguments.contains("--logictest") { exit(logicTest()) }
NSApplication.shared.setActivationPolicy(.accessory)       // before App(), whose menu bar item needs it
let delegate = App()
NSApp.delegate = delegate
NSApp.run()
