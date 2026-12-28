import Foundation
import Combine
import WatchConnectivity

final class PhoneRemote: NSObject, ObservableObject, WCSessionDelegate {
    @Published var status = "Bridge not connected"
    @Published var watchStatus = "Watch not connected"
    @Published var lastCommand = "—"
    @Published var address: String = UserDefaults.standard.string(forKey: "bridgeAddress") ?? "" {
        didSet { UserDefaults.standard.set(address, forKey: "bridgeAddress") }
    }
    @Published var token: String = UserDefaults.standard.string(forKey: "bridgeToken") ?? "" {
        didSet { UserDefaults.standard.set(token, forKey: "bridgeToken") }
    }
    private var queue: Task<Void, Never>?
    private var pending = 0
    override init() {
        super.init()
        if WCSession.isSupported() { WCSession.default.delegate = self; WCSession.default.activate() }
    }
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) { refresh(session) }
    func sessionDidBecomeInactive(_ session: WCSession) { refresh(session) }
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    func sessionReachabilityDidChange(_ session: WCSession) { refresh(session) }
    private func refresh(_ session: WCSession) {
        DispatchQueue.main.async {
            self.watchStatus = session.activationState == .activated && session.isReachable ? "Watch reachable" : "Open WristControl on watch"
        }
    }
    func session(_ session: WCSession, didReceiveMessage message: [String : Any], replyHandler: @escaping ([String : Any]) -> Void) {
        DispatchQueue.main.async {
            guard let raw = message["command"] as? String, let command = RemoteCommand(rawValue: raw) else {
                replyHandler(["message": "Invalid command"]); return
            }
            self.submit(command, reply: replyHandler)
        }
    }
    func submit(_ command: RemoteCommand?, reply: (([String: Any]) -> Void)? = nil) {
        guard pending < 4 else { reply?(["message": "Busy; try again"]); return }
        pending += 1
        let address = self.address, token = self.token
        let prior = queue
        queue = Task { @MainActor in
            await prior?.value
            defer { self.pending -= 1 }
            if let command { self.lastCommand = command.title }
            self.status = command.map { "Sending " + $0.title } ?? "Checking bridge"
            do {
                let message = try await BridgeClient.send(command, address: address, token: token)
                self.status = message
                reply?(["message": message])
            } catch {
                self.status = error.localizedDescription
                reply?(["message": self.status])
            }
        }
    }
}
