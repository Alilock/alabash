@main
struct Tests {
    static func main() {
        var state = IdleGuard()
        func check(_ seconds: Double, _ expected: IdleGuard.Action, camera: Bool = true, now: Double? = nil) {
            precondition(state.step(idle: seconds, delay: 10, camera: camera, now: now ?? seconds) == expected)
        }
        check(9.9, .wait)
        check(10, .cover, camera: false)
        check(10, .checkCamera)
        check(0, .wait, now: 12)
        check(1, .cover, now: 14)
        state = IdleGuard()
        for time in stride(from: 10.0, through: 100.0, by: 10) {
            check(time, .checkCamera)
            state.recognizedOwner()
            check(time + 9, .wait)
        }
        check(0, .wait, now: 110)
        check(10, .checkCamera, now: 120)
        let owner = FaceProfile([1] + Array(repeating: 0, count: 127))!
        precondition(FaceScan.face(owner).matches(owner))
        let stranger = FaceProfile(Array(owner.vector.reversed()))!
        precondition(!FaceScan.face(stranger).matches(owner))
        precondition(!FaceScan.unclear.matches(owner))
        precondition(!FaceScan.noFace.matches(owner))
        precondition(!FaceScan.unavailable.matches(owner))
        precondition(FaceProfile(Array(repeating: 0, count: 128)) == nil)
        precondition(Greeting.custom.display(custom: "   ") == Greeting.quiet.text)
        precondition(Greeting.custom.display(custom: "Hi\nthere") == "Hi there")
        precondition(Greeting.custom.display(custom: String(repeating: "x", count: 90)).count == 70)
        precondition(Greeting.lunch.display(custom: "unused") == Greeting.lunch.text)
        precondition(GuardMode.allCases.count == 3)
        for (tag, expected) in [("v3.0.1", "3.0.1"), ("3.10.0", "3.10.0"), ("v3.0.0", nil), ("v2.99.9", nil)] {
            let candidate = try! Release(tag_name: tag).newerVersion(than: "3.0.0")
            precondition(candidate == expected)
        }
        for invalid in ["v3.1.0-beta", "v4", "v4.0.0/other", "v4.0.0?test", "4.0.a"] {
            do {
                _ = try Release(tag_name: invalid).newerVersion(than: "3.0.0")
                preconditionFailure("Invalid tag accepted")
            } catch { }
        }
        print("Idle, face, message and update tests passed")
    }
}
