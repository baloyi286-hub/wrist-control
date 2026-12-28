import Foundation
import CoreMotion
import Combine
import WatchKit

final class MotionController: ObservableObject {
    @Published var active = false
    @Published var last = "Ready"
    @Published var symbol = "hand.wave"
    @Published var calibration: RemoteCommand?
    @Published var sensitivity: Double = 0.6 {
        didSet { detector.threshold = 0.70 - sensitivity * 0.5
            UserDefaults.standard.set(sensitivity, forKey: "sensitivity") }
    }
    @Published private(set) var trained: Set<RemoteCommand> = []
    private let manager = CMMotionManager()
    private var detector = GestureDetector()
    var onCommand: ((RemoteCommand) -> Void)?

    init() {
        if let value = UserDefaults.standard.object(forKey: "sensitivity") as? Double {
            sensitivity = value
        }
        detector.threshold = 0.70 - sensitivity * 0.5
        if let data = UserDefaults.standard.data(forKey: "templates"),
           let saved = try? JSONDecoder().decode([RemoteCommand: GestureDetector.Sample].self, from: data) {
            for (key, value) in saved { detector.templates[key] = value }
            trained = Set(saved.keys)
        }
    }

    func start() {
        guard !active else { return }
        guard manager.isDeviceMotionAvailable else { last = "Motion unavailable"; return }
        detector.reset()
        active = true
        last = "Listening"
        manager.deviceMotionUpdateInterval = 1.0 / 50.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            guard let self, self.active else { return }
            if let error { self.stop(); self.last = error.localizedDescription; return }
            guard let motion else { return }
            let a = motion.userAcceleration
            if let impulse = self.detector.sample(.init(x: a.x, y: a.y, z: a.z), at: motion.timestamp) {
                self.consume(impulse)
            }
        }
    }
    func stop() {
        manager.stopDeviceMotionUpdates()
        detector.reset()
        active = false
        calibration = nil
        last = "Paused"
    }
    func train(_ command: RemoteCommand) {
        start()
        guard active else { return }
        calibration = command
        detector.reset()
        last = "Swipe " + command.title.lowercased()
    }
    func resetCalibration() {
        detector = GestureDetector()
        detector.threshold = 0.70 - sensitivity * 0.5
        trained = []
        calibration = nil
        UserDefaults.standard.removeObject(forKey: "templates")
        last = "Calibration reset"
    }
    private func consume(_ impulse: GestureDetector.Sample) {
        if let command = calibration {
            detector.templates[command] = impulse
            trained.insert(command)
            let saved = detector.templates.filter { trained.contains($0.key) }
            if let data = try? JSONEncoder().encode(saved) {
                UserDefaults.standard.set(data, forKey: "templates")
            }
            calibration = nil
            manager.stopDeviceMotionUpdates()
            active = false
            last = "Saved " + command.title
            symbol = command.icon
            WKInterfaceDevice.current().play(.success)
            return
        }
        guard let command = detector.direction(for: impulse) else { return }
        last = command.title
        symbol = command.icon
        WKInterfaceDevice.current().play(.click)
        onCommand?(command)
    }
}
