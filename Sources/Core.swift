import AppKit
import ApplicationServices

let finderID = "com.apple.finder", totalFinderID = "com.binaryage.totalfinder.agent"

// MARK: Pure logic (covered by --logictest)

enum PathStyle: String, CaseIterable {
    case posix = "Path", url = "URL", hfs = "HFS Path", windows = "Windows Path", name = "Name"
    func format(_ path: String) -> String {
        return plain(path).precomposedStringWithCanonicalMapping      // whole Hangul syllables, not loose letters
    }
    private func plain(_ path: String) -> String {
        let u = URL(fileURLWithPath: path)
        switch self {
        case .posix: return u.path
        case .url:          // URL would take the syllables apart again
            let whole = path.precomposedStringWithCanonicalMapping
            return "file://" + (whole.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? whole)
        case .hfs:          // disk:folder:file, where a colon in the path stands for a slash in the name
            var parts = u.pathComponents.dropFirst().map { $0.replacingOccurrences(of: ":", with: "/") }
            if parts.first == "Volumes", parts.count > 1 { parts.removeFirst() }
            else { parts.insert((try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeNameKey]).volumeName) ?? "Macintosh HD", at: 0) }
            return parts.joined(separator: ":")
        case .name: return u.lastPathComponent
        case .windows:      // a mounted share becomes \\share\folder
            let p = u.path
            return (p.hasPrefix("/Volumes/") ? "/" + p.dropFirst("/Volumes".count) : p).replacingOccurrences(of: "/", with: "\\")
        }
    }
}

/// Left and right halves of an area, together covering it exactly.
func halves(_ r: CGRect) -> (CGRect, CGRect) {
    let w = (r.width / 2).rounded(.down)
    return (CGRect(x: r.minX, y: r.minY, width: w, height: r.height),
            CGRect(x: r.minX + w, y: r.minY, width: r.width - w, height: r.height))
}

/// Accessibility measures from the top left of the first screen, AppKit from its bottom left.
func flip(_ r: CGRect, _ mainHeight: CGFloat) -> CGRect { CGRect(x: r.minX, y: mainHeight - r.maxY, width: r.width, height: r.height) }

/// A cut lasts only while the clipboard still holds what was cut.
struct Cut {
    private(set) var stamp: Int?
    mutating func mark(_ n: Int) { stamp = n }
    mutating func clear() { stamp = nil }
    func isLive(_ n: Int) -> Bool { stamp == n }
}

enum Key: Equatable { case dual, cut, paste, other }
func classify(code: Int64, flags: CGEventFlags) -> Key {
    guard flags.intersection([.maskCommand, .maskShift, .maskAlternate, .maskControl]) == .maskCommand else { return .other }
    switch code { case 32: return .dual; case 7: return .cut; case 9: return .paste; default: return .other }
}

// MARK: Accessibility

struct Element {
    let ref: AXUIElement
    init(_ r: AXUIElement) { ref = r }
    func value(_ k: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(ref, k as CFString, &v) == .success ? v : nil }
    func string(_ k: String) -> String? { value(k) as? String }
    func bool(_ k: String) -> Bool { value(k) as? Bool ?? false }
    func child(_ k: String) -> Element? {
        guard let v = value(k), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return Element(v as! AXUIElement)
    }
    func list(_ k: String) -> [Element] { (value(k) as? [AXUIElement] ?? []).map(Element.init) }
    @discardableResult func press() -> Bool { AXUIElementPerformAction(ref, kAXPressAction as CFString) == .success }
    func raise() { AXUIElementPerformAction(ref, kAXRaiseAction as CFString) }
    var alive: Bool { string(kAXRoleAttribute) != nil }
    var frame: CGRect {
        get {
            var p = CGPoint.zero, s = CGSize.zero
            if let v = value(kAXPositionAttribute), CFGetTypeID(v) == AXValueGetTypeID() { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
            if let v = value(kAXSizeAttribute), CFGetTypeID(v) == AXValueGetTypeID() { AXValueGetValue(v as! AXValue, .cgSize, &s) }
            return CGRect(origin: p, size: s)
        }
        nonmutating set {
            var p = newValue.origin, s = newValue.size
            // Size, place, size: a window is held back by the screen edge at its old place.
            let size = AXValueCreate(.cgSize, &s)!, place = AXValueCreate(.cgPoint, &p)!
            AXUIElementSetAttributeValue(ref, kAXSizeAttribute as CFString, size)
            AXUIElementSetAttributeValue(ref, kAXPositionAttribute as CFString, place)
            AXUIElementSetAttributeValue(ref, kAXSizeAttribute as CFString, size)
        }
    }
}
func same(_ a: Element, _ b: Element) -> Bool { CFEqual(a.ref, b.ref) }

enum Finder {
    /// macOS's own "Resize columns to fit filenames".
    static var fitsColumns: Bool {
        get { CFPreferencesAppSynchronize(finderID as CFString); return CFPreferencesGetAppBooleanValue("_FXEnableColumnAutoSizing" as CFString, finderID as CFString, nil) }
        set { CFPreferencesSetAppValue("_FXEnableColumnAutoSizing" as CFString, newValue as CFBoolean, finderID as CFString); CFPreferencesAppSynchronize(finderID as CFString) }
    }
    static var running: NSRunningApplication? { NSRunningApplication.runningApplications(withBundleIdentifier: finderID).first }
    static var isFront: Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == finderID }
    static var totalFinderOn: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: totalFinderID).isEmpty }
    static var app: Element? {
        guard let pid = running?.processIdentifier else { return nil }
        let e = AXUIElementCreateApplication(pid); AXUIElementSetMessagingTimeout(e, 0.5); return Element(e)
    }
    static var windows: [Element] {
        (app?.list(kAXWindowsAttribute) ?? []).filter { $0.string(kAXSubroleAttribute) == kAXStandardWindowSubrole && !$0.bool(kAXMinimizedAttribute) }
    }
    /// True while a name or a search is being typed, when the keys belong to the text.
    static var isTyping: Bool {
        guard let r = app?.child(kAXFocusedUIElementAttribute)?.string(kAXRoleAttribute) else { return false }
        return [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(r)
    }
    static func script(_ s: String) -> String? {
        let p = Process(), out = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript"); p.arguments = ["-e", s]
        p.standardOutput = out; p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return nil }
        let d = out.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
        guard p.terminationStatus == 0, var t = String(data: d, encoding: .utf8) else { return nil }
        if t.hasSuffix("\n") { t.removeLast() }
        return t
    }
    /// The folder on show in the front window.
    static func folder() -> String? { script("tell application \"Finder\" to set f to insertion location as alias\nPOSIX path of f") }
}
