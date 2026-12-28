import Foundation

func assert(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}
var detector = GestureDetector()
for (vector, expected) in [
    (GestureDetector.Sample(x: 0, y: 1, z: 0), RemoteCommand.up),
    (.init(x: 0, y: -1, z: 0), .down),
    (.init(x: -1, y: 0, z: 0), .left),
    (.init(x: 1, y: 0, z: 0), .right)
] {
    detector.reset()
    assert(detector.sample(vector, at: 0) == nil, "Wait for first impulse")
    guard let captured = detector.sample(vector, at: 0.11) else { fatalError("Missing gesture") }
    assert(detector.direction(for: captured) == expected, "Wrong direction")
    assert(detector.sample(vector, at: 0.2) == nil, "Duplicate")
    assert(detector.sample(.init(x: -vector.x, y: -vector.y, z: 0), at: 0.3) == nil, "Return movement")
}
assert(detector.direction(for: .init(x: 1, y: 1, z: 0)) == nil, "Diagonal should be ignored")
detector.reset()
assert(detector.sample(.init(x: 0.1, y: 0.1, z: 0), at: 1) == nil, "Ignore jitter")
print("Gesture detector checks passed")
