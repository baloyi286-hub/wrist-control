import SwiftUI

@main
struct WristControlApp: App {
    @StateObject private var remote = PhoneRemote()
    var body: some Scene { WindowGroup { PhoneView(remote: remote) } }
}

struct PhoneView: View {
    @ObservedObject var remote: PhoneRemote
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack {
                        Image(systemName: "applewatch.radiowaves.left.and.right").font(.title2).foregroundStyle(.cyan)
                        Text(remote.watchStatus).font(.subheadline)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("TV connection").font(.headline)
                        TextField("192.168.1.10:8766", text: $remote.address)
                            .keyboardType(.numbersAndPunctuation)
                            .textContentType(.none).autocorrectionDisabled().textInputAutocapitalization(.never)
                            .textFieldStyle(.roundedBorder)
                        SecureField("Bridge token", text: $remote.token)
                            .textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
                        Button("Test connection") { remote.submit(nil) }
                            .buttonStyle(.borderedProminent).tint(.cyan)
                        Text(remote.status).font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(16).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    VStack(spacing: 12) {
                        Text("Manual remote").font(.headline)
                        Text(remote.lastCommand).font(.caption).foregroundStyle(.secondary)
                        key(.up)
                        HStack(spacing: 12) { key(.left); key(.enter); key(.right) }
                        key(.down)
                        HStack(spacing: 12) { key(.volumeDown); key(.volumeUp); key(.back); key(.home) }
                    }.frame(maxWidth: .infinity)
                    Text("Start in Gesture Test on your watch. Calibrate the four swipes, then turn Test Mode off when the bridge is connected.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding(20)
            }.navigationTitle("WristControl")
        }.preferredColorScheme(.dark)
    }
    private func key(_ command: RemoteCommand) -> some View {
        Button { remote.submit(command) } label: {
            Image(systemName: command.icon)
                .font(.system(size: 23, weight: .semibold))
                .frame(width: 64, height: 60)
                .foregroundStyle(command == .enter ? Color.black : Color.white)
                .background(command == .enter ? Color.cyan : Color(white: 0.19), in: RoundedRectangle(cornerRadius: 18))
        }.buttonStyle(.plain).accessibilityLabel(command.title)
    }
}
