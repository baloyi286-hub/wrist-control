import Foundation

// A first-impulse detector: ignore the return movement until the wrist is quiet.
struct GestureDetector {
    struct Sample: Codable {
        var x: Double
        var y: Double
        var z: Double
        var length: Double { sqrt(x*x + y*y + z*z) }
        func similarity(to other: Sample) -> Double {
            let denominator = length * other.length
            return denominator > 0 ? (x*other.x + y*other.y + z*other.z)/denominator : 0
        }
    }
    var threshold = 0.40
    var templates: [RemoteCommand: Sample] = [
        .up: .init(x: 0, y: 1, z: 0), .down: .init(x: 0, y: -1, z: 0),
        .left: .init(x: -1, y: 0, z: 0), .right: .init(x: 1, y: 0, z: 0)
    ]
    private var onset: TimeInterval?
    private var peak = Sample(x: 0, y: 0, z: 0)
    private var lockedUntil: TimeInterval = 0
    private var quietSince: TimeInterval?
    private var waitingForQuiet = false

    mutating func reset() {
        onset = nil
        peak = .init(x: 0, y: 0, z: 0)
        lockedUntil = 0
        quietSince = nil
        waitingForQuiet = false
    }

    mutating func sample(_ value: Sample, at time: TimeInterval) -> Sample? {
        if waitingForQuiet {
            if value.length < threshold * 0.4 {
                if quietSince == nil { quietSince = time }
                if time >= lockedUntil, time - (quietSince ?? time) >= 0.15 {
                    waitingForQuiet = false
                    quietSince = nil
                }
            } else { quietSince = nil }
            return nil
        }
        if onset == nil {
            guard value.length >= threshold else { return nil }
            onset = time
            peak = value
            return nil
        }
        if let start = onset, time - start < 0.10 {
            if value.length > peak.length { peak = value }
            return nil
        }
        let result = peak
        onset = nil
        waitingForQuiet = true
        lockedUntil = time + 0.45
        return result
    }

    func direction(for sample: Sample) -> RemoteCommand? {
        let ranked = templates.map { (command: $0.key, score: sample.similarity(to: $0.value)) }
            .sorted { $0.score > $1.score }
        guard let first = ranked.first, first.score >= 0.72,
              first.score - (ranked.dropFirst().first?.score ?? 0) >= 0.15 else { return nil }
        return first.command
    }
}
