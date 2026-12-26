import AppKit
import Carbon.HIToolbox
import Combine
import ServiceManagement
import SwiftUI

/// What can be set, with what it is until somebody does.
enum Setting {
    static let usual: [String: Any] = [
        "dual": true, "cut": true, "inside": true, "visor": true, "context": true, "dock": true,
        "tabHere": true, "reopen": true, "numbers": false,
        "labels": true, "strength": 38.0, "sidebar": true,
        "visorHeight": 45.0, "visorSlide": true, "visorAway": false, "visorEsc": false,
        "visorKey": kVK_ANSI_Grave, "visorMods": controlKey | optionKey,
    ]
    /// These are for the part inside Finder.
    static let insideKeys = ["dual", "context", "dock", "tabHere", "reopen", "numbers", "labels", "strength", "sidebar", "visorHeight", "visorSlide", "visorAway", "visorEsc"]
    static func forInside(_ d: UserDefaults) -> String {
        let x = Dictionary(uniqueKeysWithValues: insideKeys.map { ($0, d.double(forKey: $0)) })
        return (try? JSONSerialization.data(withJSONObject: x, options: .sortedKeys)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }
}

func shortcutName(_ key: Int, _ mods: Int) -> String {
    var s = ""
    for (m, c) in [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")] where mods & m != 0 { s += c }
    let named = [kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_UpArrow: "↑", kVK_DownArrow: "↓", kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_ANSI_Grave: "`",
                 kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12"]
    if let n = named[key] { return s + n }
    // the letter on the key of the Latin keyboard, whatever language is on
    guard let src = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(), let p = TISGetInputSourceProperty(src, kTISPropertyUnicodeKeyLayoutData) else { return s + "\(key)" }
    let data = Unmanaged<CFData>.fromOpaque(p).takeUnretainedValue() as Data
    var dead: UInt32 = 0, n = 0, out = [UniChar](repeating: 0, count: 4)
    let ok = data.withUnsafeBytes { UCKeyTranslate($0.bindMemory(to: UCKeyboardLayout.self).baseAddress!, UInt16(key), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &n, &out) }
    return ok == noErr && n > 0 ? s + String(utf16CodeUnits: out, count: n).uppercased() : s + "\(key)"
}

/// Press it, then the keys wanted.
struct ShortcutField: View {
    @AppStorage("visorKey") var key = kVK_ANSI_Grave
    @AppStorage("visorMods") var mods = controlKey | optionKey
    @State private var monitor: Any?
    let listening: (Bool) -> Void
    var body: some View {
        HStack {
            Button(monitor == nil ? shortcutName(key, mods) : "새 단축키를 누르세요…") { monitor == nil ? listen() : stop() }.frame(minWidth: 150)
            if key != kVK_ANSI_Grave || mods != controlKey | optionKey { Button("기본값") { stop(); key = kVK_ANSI_Grave; mods = controlKey | optionKey; listening(false) } }
        }.onDisappear(perform: stop)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }      // or the shortcut would stay off
    }
    private func listen() {
        listening(true)          // the old one must not fire meanwhile
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            let f = e.modifierFlags; var m = 0
            if f.contains(.control) { m |= controlKey }; if f.contains(.option) { m |= optionKey }; if f.contains(.shift) { m |= shiftKey }; if f.contains(.command) { m |= cmdKey }
            if Int(e.keyCode) == kVK_Escape, m == 0 { stop(); return nil }
            let fKey = f.contains(.function) && shortcutName(Int(e.keyCode), 0).hasPrefix("F")
            guard fKey || m & (controlKey | optionKey | cmdKey) != 0 else { NSSound.beep(); return nil }        // a plain letter would be lost everywhere
            key = Int(e.keyCode); mods = m; stop(); return nil
        }
    }
    private func stop() { guard let m = monitor else { return }; NSEvent.removeMonitor(m); monitor = nil; listening(false) }
}

struct SettingsView: View {
    let app: App
    @AppStorage("inside") var inside = true
    @AppStorage("cut") var cut = true
    @AppStorage("context") var context = true
    @AppStorage("dock") var dock = true
    @AppStorage("dual") var dual = true
    @AppStorage("tabHere") var tabHere = true
    @AppStorage("reopen") var reopen = true
    @AppStorage("numbers") var numbers = false
    @AppStorage("labels") var labels = true
    @AppStorage("strength") var strength = 38.0
    @AppStorage("sidebar") var sidebar = true
    @AppStorage("visor") var visor = true
    @AppStorage("visorHeight") var visorHeight = 45.0
    @AppStorage("visorSlide") var visorSlide = true
    @AppStorage("visorAway") var visorAway = false
    @AppStorage("visorEsc") var visorEsc = false
    @AppStorage("settingsTab") var tab = "general"
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var columns = Finder.fitsColumns
    @State private var state = ""
    @State private var trusted = AXIsProcessTrusted()
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        TabView(selection: $tab) {
            page { general }.tabItem { Label("일반", systemImage: "gearshape") }.tag("general")
            page { tabs }.tabItem { Label("탭", systemImage: "rectangle.topthird.inset.filled") }.tag("tabs")
            page { visorPage }.tabItem { Label("Visor", systemImage: "rectangle.bottomhalf.inset.filled") }.tag("visor")
            page { looks }.tabItem { Label("보기", systemImage: "paintpalette") }.tag("looks")
        }
        .frame(width: 520, height: 430)
        .onAppear(perform: look).onReceive(tick) { _ in look() }
    }
    private func page<V: View>(@ViewBuilder _ v: () -> V) -> some View { Form(content: v).formStyle(.grouped) }
    private func look() { state = app.inside.state; trusted = AXIsProcessTrusted(); login = SMAppService.mainApp.status == .enabled }
    private func note(_ s: String) -> some View { Text(s).font(.callout).foregroundStyle(.secondary) }

    @ViewBuilder private var general: some View {
        Section {
            LabeledContent("상태") { Text(state).foregroundStyle(app.inside.isIn ? .green : .secondary) }
            if !trusted { LabeledContent("손쉬운 사용 권한이 필요합니다") { Button("권한 켜기…") { app.openPrivacy() } } }
            Toggle("로그인할 때 열기", isOn: Binding(get: { login }, set: { _ in app.login(); look() }))
            Toggle("Finder 안에서 작동", isOn: $inside)
            note("탭 막대, Visor, 색상, 오른쪽 클릭 메뉴, Dock 막대가 모두 여기에 딸려 있습니다.")
        }
        Section {
            Toggle("⌘X, ⌘V로 파일 이동", isOn: $cut)
            Toggle("오른쪽 클릭 메뉴에 잘라내기, 경로 복사 넣기", isOn: $context).disabled(!inside)
            Toggle("복사할 때 Dock 아이콘에 진행 막대", isOn: $dock).disabled(!inside)
        }
    }
    @ViewBuilder private var tabs: some View {
        Section {
            Toggle("새 탭을 보고 있던 폴더로 열기", isOn: $tabHere)
            Toggle("⇧⌘T로 닫은 탭 다시 열기", isOn: $reopen)
            Toggle("⌘1~⌘9로 탭 바꾸기", isOn: $numbers)
            note("켜면 ⌘1~⌘4로 보기 방식을 바꾸는 Finder 단축키 대신 탭이 바뀝니다. ⌘9는 마지막 탭입니다.")
        }.disabled(!inside)
        Section { Toggle("⌘U로 듀얼 모드", isOn: $dual) }
    }
    @ViewBuilder private var visorPage: some View {
        Section {
            Toggle("단축키로 Visor 열기", isOn: $visor)
            LabeledContent("단축키") { ShortcutField { app.pauseVisorKey($0) } }.disabled(!visor)
        }.disabled(!inside)
        Section {
            LabeledContent("높이") { HStack { Slider(value: $visorHeight, in: 25...90, step: 5); Text("\(Int(visorHeight))%").monospacedDigit().frame(width: 44, alignment: .trailing) } }
            Toggle("미끄러지듯 올라오기", isOn: $visorSlide)
            Toggle("다른 앱을 누르면 내리기", isOn: $visorAway)
            Toggle("Esc로 내리기", isOn: $visorEsc)
        }.disabled(!inside)
    }
    @ViewBuilder private var looks: some View {
        Section {
            Toggle("태그 색을 파일 이름에 칠하기", isOn: $labels)
            LabeledContent("진하기") { HStack { Slider(value: $strength, in: 15...70, step: 1); Text("\(Int(strength))%").monospacedDigit().frame(width: 44, alignment: .trailing) } }.disabled(!labels)
            Toggle("사이드바 아이콘을 컬러로", isOn: $sidebar)
        }.disabled(!inside)
        Section {
            Toggle("컬럼 보기에서 파일 이름에 맞게 너비 조절", isOn: Binding(get: { columns }, set: { Finder.fitsColumns = $0; columns = $0 }))
            note("macOS의 기능입니다. Finder를 다시 켜면 적용됩니다.")
        }
    }
}

final class SettingsWindow {
    private var window: NSWindow?
    func show(_ app: App) {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(app: app)))
            w.title = "Finder Mate 설정"; w.styleMask = [.titled, .closable, .miniaturizable]; w.isReleasedWhenClosed = false; w.center(); window = w
        }
        NSApp.activate(ignoringOtherApps: true); window?.makeKeyAndOrderFront(nil)
    }
}
