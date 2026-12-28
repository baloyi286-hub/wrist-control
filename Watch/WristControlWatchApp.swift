import SwiftUI
import WatchKit

@main
struct WristControlWatchApp: App {
    var body: some Scene { WindowGroup { RemoteView() } }
}

struct RemoteView: View {
    @StateObject private var motion = MotionController()
    @StateObject private var link = WatchLink()
    @AppStorage("testOnly") private var testOnly = true
    @State private var settings = false
    @State private var crown = 0.0
    @State private var previousCrown = 0.0
    @Environment(\.scenePhase) private var phase

    var body: some View {
        VStack(spacing: 7) {
            HStack {
                Circle().fill(motion.active ? Color.green : Color.gray).frame(width: 7, height: 7)
                Text(testOnly ? "Gesture test" : "TV remote").font(.caption2)
                Spacer()
                Button { motion.stop(); settings = true } label: {
                    Image(systemName: "gearshape").font(.body)
                }.buttonStyle(.plain).accessibilityLabel("Settings")
            }
            Image(systemName: motion.symbol)
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(.cyan)
            Text(motion.last).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
            Button {
                command(.enter)
            } label: {
                Label("Select", systemImage: "checkmark").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(.cyan).foregroundStyle(.black)
            .handGestureShortcut(.primaryAction)
            HStack(spacing: 8) {
                Button { motion.active ? motion.stop() : motion.start() } label: {
                    Image(systemName: motion.active ? "pause.fill" : "play.fill")
                }.accessibilityLabel(motion.active ? "Pause gestures" : "Start gestures")
                Button { settings = true; motion.stop() } label: {
                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                }.accessibilityLabel("Manual controls")
            }.buttonStyle(.bordered)
            Text(testOnly ? "No TV commands sent" : link.status)
                .font(.system(size: 10)).lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
        .focusable()
        .digitalCrownRotation($crown, from: -1000, through: 1000, by: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
        .onChange(of: crown) { _, value in
            if abs(value - previousCrown) >= 1 {
                command(value > previousCrown ? .volumeUp : .volumeDown)
                previousCrown = value
            }
        }
        .onAppear { motion.onCommand = { c in if UserDefaults.standard.object(forKey: "testOnly") as? Bool == false { link.send(c) } } }
        .onChange(of: phase) { _, value in if value != .active { motion.stop() } }
        .sheet(isPresented: $settings) {
            ScrollView {
                VStack(spacing: 10) {
                    Toggle("Test mode", isOn: $testOnly)
                    Text("Sensitivity").font(.caption)
                    Slider(value: $motion.sensitivity, in: 0.1...1)
                    Text("Calibrate in your normal watch position").font(.caption2)
                    ForEach(RemoteCommand.directions, id: \.self) { direction in
                        Button {
                            motion.train(direction)
                        } label: {
                            Label(direction.title, systemImage: motion.trained.contains(direction) ? "checkmark.circle.fill" : direction.icon)
                        }
                    }
                    Text(motion.last).font(.caption).foregroundStyle(.cyan)
                    Button("Reset calibration") { motion.resetCalibration() }
                    Divider()
                    Text("Manual remote").font(.headline)
                    HStack { remoteButton(.up) }
                    HStack { remoteButton(.left); remoteButton(.enter); remoteButton(.right) }
                    HStack { remoteButton(.down) }
                    HStack { remoteButton(.back); remoteButton(.home) }
                    Button("Done") { motion.stop(); settings = false }
                }
            }
            .onDisappear { motion.stop() }
        }
    }
    private func remoteButton(_ c: RemoteCommand) -> some View {
        Button { command(c) } label: { Image(systemName: c.icon) }
            .accessibilityLabel(c.title)
    }
    private func command(_ c: RemoteCommand) {
        motion.last = c.title
        motion.symbol = c.icon
        WKInterfaceDevice.current().play(.click)
        if !testOnly { link.send(c) }
    }
}
