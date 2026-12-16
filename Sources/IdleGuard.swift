import Foundation

struct IdleGuard {
    enum Action: Equatable { case wait, checkCamera, cover }
    private var nextCheck: TimeInterval = 0
    private var started: TimeInterval?

    mutating func step(idle: TimeInterval, delay: TimeInterval, camera: Bool,
                       now: TimeInterval) -> Action {
        // Activity during a capture must not let a different person cancel it.
        if let started { return now - started >= 4 ? .cover : .wait }
        guard idle >= delay else {
            nextCheck = 0
            return .wait
        }
        guard camera else { return .cover }
        guard now >= nextCheck else { return .wait }
        started = now
        return .checkCamera
    }

    mutating func recognizedOwner() {
        nextCheck = (started ?? 0) + 10
        started = nil
    }
}
