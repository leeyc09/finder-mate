import FinderSync
import AppKit
import Carbon.HIToolbox
import Combine
import ServiceManagement
import SwiftUI

/// What can be set, with what it is until somebody does.
enum Setting {
    static let usual: [String: Any] = [
        "dual": true, "cut": true, "inside": true, "visor": true, "context": true, "dock": true,
        "tabHere": true, "reopen": true, "numbers": false, "restore": true, "narrow": false,
        "labels": true, "strength": 38.0, "sidebar": true,
        "visorHeight": 45.0, "visorSlide": true, "visorAway": false, "visorEsc": false,
        "language": "", "updates": true, "visorKey": kVK_ANSI_V, "visorMods": controlKey | optionKey,
    ]
    /// These are for the part inside Finder.
    static let insideKeys = ["dual", "context", "dock", "tabHere", "reopen", "numbers", "restore", "narrow", "labels", "strength", "sidebar", "visorHeight", "visorSlide", "visorAway", "visorEsc"]
    static func forInside(_ d: UserDefaults) -> String {
        var x: [String: Any] = Dictionary(uniqueKeysWithValues: insideKeys.map { ($0, d.double(forKey: $0)) }); x["lang"] = Words.code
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
    @AppStorage("visorKey") var key = kVK_ANSI_V
    @AppStorage("visorMods") var mods = controlKey | optionKey
    @State private var monitor: Any?
    let listening: (Bool) -> Void
    var body: some View {
        HStack {
            Button(monitor == nil ? shortcutName(key, mods) : tr("shortcut.press")) { monitor == nil ? listen() : stop() }.frame(minWidth: 150)
            if key != kVK_ANSI_V || mods != controlKey | optionKey { Button(tr("shortcut.reset")) { stop(); key = kVK_ANSI_V; mods = controlKey | optionKey; listening(false) } }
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
    @AppStorage("restore") var restore = true
    @AppStorage("narrow") var narrow = false
    @AppStorage("labels") var labels = true
    @AppStorage("strength") var strength = 38.0
    @AppStorage("sidebar") var sidebar = true
    @AppStorage("visor") var visor = true
    @AppStorage("visorHeight") var visorHeight = 45.0
    @AppStorage("visorSlide") var visorSlide = true
    @AppStorage("visorAway") var visorAway = false
    @AppStorage("visorEsc") var visorEsc = false
    @AppStorage("settingsTab") var tab = "general"
    @AppStorage("language") var language = ""
    @AppStorage("updates") var updates = true
    @State private var asking = false
    @State private var answer: Updates.Answer?
    @State private var newer: String?
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var columns = Finder.fitsColumns
    @State private var state = ""
    @State private var menuOn = FIFinderSyncController.isExtensionEnabled
    @State private var trusted = AXIsProcessTrusted()
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var basic: Bool { app.inside.isBasic }
    private var noInside: Bool { basic || !inside }

    var body: some View {
        TabView(selection: $tab) {
            page { general }.tabItem { Label(tr("tab.general"), systemImage: "gearshape") }.tag("general")
            page { tabs }.tabItem { Label(tr("tab.tabs"), systemImage: "rectangle.topthird.inset.filled") }.tag("tabs")
            page { visorPage }.tabItem { Label("Visor", systemImage: "rectangle.bottomhalf.inset.filled") }.tag("visor")
            page { looks }.tabItem { Label(tr("tab.looks"), systemImage: "paintpalette") }.tag("looks")
        }
        .frame(width: 560, height: 470)
        .onChange(of: language) { DispatchQueue.main.async(execute: app.reword) }
        .onAppear(perform: look).onReceive(tick) { _ in look() }
    }
    private func page<V: View>(@ViewBuilder _ v: () -> V) -> some View { Form(content: v).formStyle(.grouped) }
    private func look() { menuOn = FIFinderSyncController.isExtensionEnabled; state = app.inside.state; trusted = AXIsProcessTrusted(); login = SMAppService.mainApp.status == .enabled; newer = app.updates.newer }
    private func note(_ s: String) -> some View { Text(s).font(.callout).foregroundStyle(.secondary) }

    @ViewBuilder private var general: some View {
        Section {
            LabeledContent(tr("status")) { Text(state).foregroundStyle(app.inside.isIn || basic && trusted ? .green : .secondary) }
            if !trusted { LabeledContent(tr("ax.needed")) { Button(tr("ax.open")) { app.openPrivacy() } } }
            Picker(tr("language"), selection: $language) {
                Text(tr("language.system")).tag("")
                ForEach(Words.all, id: \.self) { Text(Words.names[$0]!).tag($0) }
            }
            Toggle(tr("login"), isOn: Binding(get: { login }, set: { _ in app.login(); look() }))
            if basic { note(tr("basic.note")) } else { Toggle(tr("inside"), isOn: $inside); note(tr("inside.note")) }
        }
        Section {
            Toggle(tr("cut"), isOn: $cut)
            Toggle(tr("context"), isOn: $context).disabled(!basic && !inside)
            if basic, context, !menuOn { LabeledContent(tr("menu.enable")) { Button(tr("menu.enable.open")) { FIFinderSyncController.showExtensionManagementInterface() } } }
            Toggle(tr("dock"), isOn: $dock).disabled(noInside)
        }
        Section {
            Toggle(tr("updates"), isOn: $updates)
            LabeledContent(tr("version", Updates.mine)) {
                HStack {
                    if let v = newer { Button(tr("update.get", v)) { app.updates.open() } }
                    else {
                        if asking { ProgressView().controlSize(.small) } else if answer == .current { Text(tr("update.none")) } else if answer == .failed { Text(tr("update.failed")) }
                        Button(tr("update.check")) { asking = true; app.updates.ask { answer = $0; asking = false; look() } }.disabled(asking)
                    }
                }
            }
        }
    }
    @ViewBuilder private var tabs: some View {
        Section {
            Toggle(tr("tabHere"), isOn: $tabHere)
            Toggle(tr("reopen"), isOn: $reopen)
            Toggle(tr("restore"), isOn: $restore)
            Toggle(tr("narrow"), isOn: $narrow)
            Toggle(tr("numbers"), isOn: $numbers)
            note(tr("numbers.note"))
        }.disabled(noInside)
        Section { Toggle(tr("dual"), isOn: $dual) }
        if basic { Section { note(tr("basic.need")) } }
    }
    @ViewBuilder private var visorPage: some View {
        Section {
            Toggle(tr("visor"), isOn: $visor)
            LabeledContent(tr("shortcut")) { ShortcutField { app.pauseVisorKey($0) } }.disabled(!visor)
        }.disabled(!basic && !inside)
        Section {
            LabeledContent(tr("height")) { HStack { Slider(value: $visorHeight, in: 25...90, step: 5); Text("\(Int(visorHeight))%").monospacedDigit().frame(width: 44, alignment: .trailing) } }
            Toggle(tr("slide"), isOn: $visorSlide).disabled(basic)
            Toggle(tr("away"), isOn: $visorAway)
            Toggle(tr("esc"), isOn: $visorEsc).disabled(basic)
        }.disabled(!basic && !inside)
        if basic { Section { note(tr("basic.need")) } }
    }
    @ViewBuilder private var looks: some View {
        if basic { Section { note(tr("basic.need")) } }
        Section {
            Toggle(tr("labels"), isOn: $labels)
            LabeledContent(tr("strength")) { HStack { Slider(value: $strength, in: 15...70, step: 1); Text("\(Int(strength))%").monospacedDigit().frame(width: 44, alignment: .trailing) } }.disabled(!labels)
            Toggle(tr("sidebar"), isOn: $sidebar)
        }.disabled(noInside)
        Section {
            Toggle(tr("columns"), isOn: Binding(get: { columns }, set: { Finder.fitsColumns = $0; columns = $0 }))
            note(tr("columns.note"))
        }
    }
}

final class SettingsWindow {
    private var window: NSWindow?
    /// Another language: all anew, as tabs keep the width of their old names.
    func reword(_ app: App) {
        guard let w = window else { return }
        let top = NSPoint(x: w.frame.minX, y: w.frame.maxY)
        w.contentViewController = NSHostingController(rootView: SettingsView(app: app)); w.title = tr("title"); w.setFrameTopLeftPoint(top)
    }
    func show(_ app: App) {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 470), styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false; window = w; reword(app); w.center()
        }
        NSApp.activate(ignoringOtherApps: true); window?.makeKeyAndOrderFront(nil)
    }
}
