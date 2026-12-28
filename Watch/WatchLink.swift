import Foundation
import Combine
import WatchConnectivity

final class WatchLink: NSObject, ObservableObject, WCSessionDelegate {
    @Published private(set) var reachable = false
    @Published private(set) var status = "Phone disconnected"
    override init() {
        super.init()
        if WCSession.isSupported() { WCSession.default.delegate = self; WCSession.default.activate() }
    }
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        refresh(session)
    }
    func sessionReachabilityDidChange(_ session: WCSession) { refresh(session) }
    private func refresh(_ session: WCSession) {
        DispatchQueue.main.async {
            self.reachable = session.activationState == .activated && session.isReachable
            self.status = self.reachable ? "Phone connected" : "Phone disconnected"
        }
    }
    func send(_ command: RemoteCommand) {
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else {
            status = "Open iPhone app"; return
        }
        status = "Sending " + command.title
        session.sendMessage(["command": command.rawValue], replyHandler: { reply in
            DispatchQueue.main.async {
                self.status = reply["message"] as? String ?? "No response"
            }
        }, errorHandler: { error in
            DispatchQueue.main.async { self.status = error.localizedDescription }
        })
    }
}
