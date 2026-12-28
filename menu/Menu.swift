import Cocoa
import FinderSync

/// The right-click menu of basic mode, as a Finder extension, which macOS allows with all its protection on.
/// It only puts what is selected on the clipboard; the app does the rest. Without the app, or in full mode, it shows nothing.
@objc(FinderMateMenu) final class FinderMateMenu: FIFinderSync {
    private let center = DistributedNotificationCenter.default(), finder = FIFinderSyncController.default()
    private var on = false, cut = -1

    override init() {
        super.init()
        finder.directoryURLs = [URL(fileURLWithPath: "/")]
        // "<1 or 0>:<clipboard count of the cut files, or -1>:<language>"
        center.addObserver(forName: .init("local.findermate.menu"), object: nil, queue: .main) { [weak self] n in
            let p = (n.object as? String ?? "").split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard p.count == 3 else { return }
            self?.on = p[0] == "1"; self?.cut = Int(p[1]) ?? -1; UserDefaults.standard.set(p[2], forKey: "language")
        }
        center.addObserver(forName: .init("local.findermate.hello"), object: nil, queue: .main) { [weak self] _ in self?.tell("here") }      // for the report (Sources/Report.swift)
        tell("menu:0")
    }
    private func tell(_ s: String) { center.postNotificationName(.init("local.findermate.ask"), object: s, userInfo: nil, deliverImmediately: true) }

    override func menu(for kind: FIMenuKind) -> NSMenu? {
        guard on, kind == .contextualMenuForItems || kind == .contextualMenuForContainer,
              !NSRunningApplication.runningApplications(withBundleIdentifier: "local.findermate").isEmpty else { return nil }
        let m = NSMenu()
        if kind == .contextualMenuForItems { m.addItem(withTitle: tr("finder.cut"), action: #selector(cutFiles), keyEquivalent: "") }
        else if cut >= 0, cut == NSPasteboard.general.changeCount { m.addItem(withTitle: tr("finder.move"), action: #selector(moveHere), keyEquivalent: "") }
        let sub = NSMenu()
        for (k, a) in [("posix", #selector(posix)), ("url", #selector(url)), ("hfs", #selector(hfs)), ("windows", #selector(windows)), ("name", #selector(name))] { sub.addItem(withTitle: tr("path." + k), action: a, keyEquivalent: "") }
        m.addItem(withTitle: tr("path.copy"), action: nil, keyEquivalent: "").submenu = sub
        return m
    }
    private func put(_ what: String, _ files: [URL]) {
        guard !files.isEmpty else { return }
        let board = NSPasteboard.general; board.clearContents()
        // macOS drops file addresses that come from a sandbox, without an error. So this is a list for the app, which writes the real ones.
        board.setString(files.map(\.absoluteString).joined(separator: "\n"), forType: .init("local.findermate.files"))
        tell("\(what):\(board.changeCount)")
    }
    private func path(_ style: String) {
        let picked = finder.selectedItemURLs() ?? []
        put("path:" + style, picked.isEmpty ? finder.targetedURL().map { [$0] } ?? [] : picked)
    }
    @objc func cutFiles() { put("cut", finder.selectedItemURLs() ?? []) }
    @objc func moveHere() { tell("move:\(NSPasteboard.general.changeCount)") }
    // Finder hands back only the action of an item, so there is one for each.
    @objc func posix() { path("Path") }
    @objc func url() { path("URL") }
    @objc func hfs() { path("HFS Path") }
    @objc func windows() { path("Windows Path") }
    @objc func name() { path("Name") }
}
