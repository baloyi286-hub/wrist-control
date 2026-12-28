import Foundation

enum RemoteCommand: String, CaseIterable, Codable {
    case up, down, left, right, enter, volumeUp, volumeDown, back, home
    var title: String {
        switch self {
        case .volumeUp: return "Volume up"
        case .volumeDown: return "Volume down"
        case .enter: return "Select"
        default: return rawValue.capitalized
        }
    }
    var icon: String {
        switch self {
        case .up: return "arrow.up"
        case .down: return "arrow.down"
        case .left: return "arrow.left"
        case .right: return "arrow.right"
        case .enter: return "checkmark"
        case .volumeUp: return "speaker.plus"
        case .volumeDown: return "speaker.minus"
        case .back: return "arrow.uturn.backward"
        case .home: return "house"
        }
    }
    static let directions: [Self] = [.up, .down, .left, .right]
}
