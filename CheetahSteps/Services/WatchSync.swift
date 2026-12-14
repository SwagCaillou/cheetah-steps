import Foundation
import Observation
import WatchConnectivity

/// Talks to the Apple Watch app: sends it today's progress and receives activities added on the watch.
@Observable
final class WatchSync: NSObject, WCSessionDelegate {
    /// Activities added on the watch that the home screen still has to save.
    private(set) var incoming: [WatchEntry] = WatchSync.loadIncoming()

    @ObservationIgnored private var lastSent: WatchSnapshot?
    @ObservationIgnored private var waiting: WatchSnapshot?

    private static let incomingKey = "watchIncoming"
    private static let appliedKey = "watchAppliedIDs"

    override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Ids of watch activities already saved on the iPhone (the latest 200).
    static var appliedIDs: [String] {
        get { UserDefaults.standard.stringArray(forKey: appliedKey) ?? [] }
        set { UserDefaults.standard.set(Array(newValue.suffix(200)), forKey: appliedKey) }
    }

    /// Call after saving the incoming activities.
    func markSaved(_ entries: [WatchEntry]) {
        let ids = Set(entries.map(\.id))
        WatchSync.appliedIDs += entries.map(\.id)
        incoming.removeAll { ids.contains($0.id) }
        WatchSync.saveIncoming(incoming)
    }

    /// Sends today's numbers to the watch, if one is paired and the app is on it.
    func send(_ snapshot: WatchSnapshot) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { waiting = snapshot; return }
        guard session.isPaired, session.isWatchAppInstalled, snapshot != lastSent,
              let data = try? JSONEncoder().encode(snapshot) else { return }
        do {
            try session.updateApplicationContext(["snapshot": data])
            lastSent = snapshot
        } catch {
            waiting = snapshot
        }
    }

    // MARK: WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            if let snapshot = self.waiting {
                self.waiting = nil
                self.send(snapshot)
            }
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        // The user switched to another watch: start talking to the new one.
        session.activate()
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        DispatchQueue.main.async {
            if let snapshot = self.lastSent ?? self.waiting {
                self.lastSent = nil
                self.send(snapshot)
            }
        }
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let entry = WatchEntry(userInfo: userInfo) else { return }
        DispatchQueue.main.async {
            guard !WatchSync.appliedIDs.contains(entry.id), !self.incoming.contains(where: { $0.id == entry.id }) else { return }
            self.incoming.append(entry)
            WatchSync.saveIncoming(self.incoming)
        }
    }

    // MARK: Storage (so nothing is lost if the app closes before saving)

    private static func loadIncoming() -> [WatchEntry] {
        guard let data = UserDefaults.standard.data(forKey: incomingKey) else { return [] }
        return (try? JSONDecoder().decode([WatchEntry].self, from: data)) ?? []
    }

    private static func saveIncoming(_ entries: [WatchEntry]) {
        UserDefaults.standard.set(try? JSONEncoder().encode(entries), forKey: incomingKey)
    }
}
