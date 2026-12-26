import AppKit
import UserNotifications

/// Asks GitHub once a day whether there is a newer release. It only tells: nothing is downloaded or installed.
final class Updates: NSObject, UNUserNotificationCenterDelegate {
    static let page = URL(string: "https://github.com/leeyc09/finder-mate/releases/latest")!      // always this page, whatever the answer says
    static let mine = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    enum Answer: Equatable { case newer(String), current, failed }
    private let source = URL(string: ProcessInfo.processInfo.environment["FINDERMATE_UPDATES"] ?? "https://api.github.com/repos/leeyc09/finder-mate/releases/latest")!      // the variable is for tests
    private let store = UserDefaults.standard
    private var timer: Timer?
    private(set) var newer: String?
    var onChange: () -> Void = {}

    /// 0.10 is after 0.9, and 1.0 is the same as 1. Anything that is not made of numbers is no version.
    static func numbers(_ s: String) -> [Int]? {
        let p = (s.hasPrefix("v") ? String(s.dropFirst()) : s).split(separator: ".", omittingEmptySubsequences: false).map { $0.allSatisfy { $0.isASCII && $0.isNumber } ? Int($0) : nil }
        guard !p.isEmpty, p.count <= 4, !p.contains(nil) else { return nil }
        var n = p.compactMap { $0 }; while n.count > 1, n.last == 0 { n.removeLast() }
        return n
    }
    static func read(_ data: Data?, status: Int, mine: String) -> Answer {
        if status == 404 { return .current }       // nothing has been released yet
        guard status == 200, let data, let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let tag = j["tag_name"] as? String, let a = numbers(tag), let b = numbers(mine) else { return .failed }
        return b.lexicographicallyPrecedes(a) ? .newer(tag.hasPrefix("v") ? String(tag.dropFirst()) : tag) : .current
    }
    func start() {
        UNUserNotificationCenter.current().delegate = self
        timer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in self?.daily() }      // hourly, as the Mac may sleep through a whole day
        timer?.tolerance = 600
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in self?.daily() }
    }
    private func daily() {
        guard store.bool(forKey: "updates") else { return }
        let ago = Date().timeIntervalSince1970 - store.double(forKey: "updateAsked")
        if !asked || ago < 0 || ago > 86400 { ask { _ in } }        // at each start too, as the answer is not kept
    }
    private var asked = false        // in this run
    func ask(_ done: @escaping (Answer) -> Void) {
        asked = true
        var r = URLRequest(url: source, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20); r.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept"); r.setValue("FinderMate", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: r) { data, answer, _ in
            let a = Self.read(data, status: (answer as? HTTPURLResponse)?.statusCode ?? 0, mine: Self.mine)
            DispatchQueue.main.async { [self] in
                if a != .failed { store.set(Date().timeIntervalSince1970, forKey: "updateAsked") }
                if case .newer(let v) = a { newer = v; tell(v) } else if a == .current { newer = nil }
                onChange(); done(a)
            }
        }.resume()
    }
    /// One notification for each version. macOS asks for permission only now, when there is something to say; without it the menu and the settings still show it.
    private func tell(_ v: String) {
        guard store.bool(forKey: "updates"), store.string(forKey: "updateTold") != v else { return }
        let c = UNUserNotificationCenter.current()
        c.requestAuthorization(options: [.alert]) { ok, _ in
            guard ok else { return }
            DispatchQueue.main.async { [self] in
                let n = UNMutableNotificationContent(); n.title = tr("update.new", v); n.body = tr("update.body")
                c.add(UNNotificationRequest(identifier: "update", content: n, trigger: nil)) { e in if e == nil { DispatchQueue.main.async { self.store.set(v, forKey: "updateTold") } } }
            }
        }
    }
    func open() { NSWorkspace.shared.open(Self.page) }
    func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse, withCompletionHandler done: @escaping () -> Void) {
        if r.actionIdentifier == UNNotificationDefaultActionIdentifier { DispatchQueue.main.async { self.open() } }
        done()
    }
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification, withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) { done([.banner, .list]) }
}
