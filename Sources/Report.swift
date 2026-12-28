import AppKit
import FinderSync

/// What works and what does not, for install.sh. Only the running app can tell: macOS gives its permission to the app, not to a command in Terminal.
/// So "FinderMate --status" asks the running app, and prints what it says. It stays on this Mac and names no files.
final class Report {
    private static let ask = Notification.Name("local.findermate.report"), answer = Notification.Name("local.findermate.reported"), hello = Notification.Name("local.findermate.hello")
    private let center = DistributedNotificationCenter.default()
    private var menuAnswered = false

    /// on: it answered. silent: turned on in macOS, but it does not answer, so macOS may have blocked it. off: not turned on in macOS. unused: not wanted.
    static func menu(basic: Bool, wanted: Bool, enabled: Bool, answered: Bool) -> String { !basic || !wanted ? "unused" : !enabled ? "off" : answered ? "on" : "silent" }

    func start(_ inside: Inside, wantsMenu: @escaping () -> Bool) {
        center.addObserver(forName: Report.ask, object: nil, queue: .main) { [self] _ in
            menuAnswered = false; center.postNotificationName(Report.hello, object: nil, userInfo: nil, deliverImmediately: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [self] in
                let lines = ["version=\(Updates.mine)", "mode=\(inside.isBasic ? "basic" : "full")", "inside=\(inside.isIn ? 1 : 0)", "state=\(inside.state)", "accessibility=\(AXIsProcessTrusted() ? 1 : 0)",
                             "menu=\(Report.menu(basic: inside.isBasic, wanted: wantsMenu(), enabled: FIFinderSyncController.isExtensionEnabled, answered: menuAnswered))"]
                center.postNotificationName(Report.answer, object: lines.joined(separator: "\n"), userInfo: nil, deliverImmediately: true)
            }
        }
    }
    func heardMenu() { menuAnswered = true }

    static func printed() -> Int32 {
        let center = DistributedNotificationCenter.default(); var got: String?
        center.addObserver(forName: answer, object: nil, queue: nil) { got = $0.object as? String }
        center.postNotificationName(ask, object: nil, userInfo: nil, deliverImmediately: true)
        let end = Date() + 4
        while got == nil, Date() < end { RunLoop.current.run(until: Date() + 0.05) }
        if let got { print(got) }
        return got == nil ? 1 : 0
    }
}
