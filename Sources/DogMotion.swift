import SwiftUI
import SceneKit

struct DogPose {
    var x = 0.5, size = 1.0, yaw = 0.0, look = 0.0, tilt = 0.0, walk = 0.0, sit = 0.0
    var phase = 0.0, bark = 0.0, elevation = 0.0
    var happy = false, alert = false

    static func pose(_ mode: DogMode, time t: Double, in area: CGSize) -> DogPose {
        var p = DogPose()
        let watch = sin(t * 1.8)
        switch mode {
        case .patrol:
            let ratio = max(0.5,area.width/max(1,area.height))
            p.size = min(0.225,ratio*0.24)
            let margin = 0.79*p.size/ratio
            let distance = (1-2*margin)*ratio/p.size
            let duration = max(3, distance*1.74)
            let leg = duration+6.5
            let elapsed = t + duration*0.44
            let u = elapsed.truncatingRemainder(dividingBy:leg)
            let side = Int(elapsed/leg).isMultiple(of:2) ? 1.0 : -1.0
            let position = min(1,u/duration)
            let rest = u-duration
            p.x = 0.5 + side*(position-0.5)*(1-2*margin)
            p.walk = smooth(u/0.34)*smooth(-rest/0.4)
            p.phase = position*distance*3.54
            p.sit = smooth((rest-0.55)/0.76) * smooth((6.02-rest)/0.7)
            let turn = smooth((rest+0.3)/1.1)
            p.yaw = side*(1.51-turn*1.24-smooth((rest-5.46)/1.04)*1.78)
            p.look = (1-p.walk)*(watch*0.57-0.21*side) + 0.09*sin(t*2.2)
            p.tilt = p.sit*0.17*sin(t*2.3)
        case .checking, .unclear, .welcome:
            p.size = mode == .unclear ? 0.30 : 0.265
            p.x = 0.5
            p.yaw = -0.42
            p.look = 0.42+watch*0.13
            p.happy = mode == .welcome
            p.sit = mode == .unclear ? smooth(t*2) : 0
            p.tilt = mode == .unclear ? 0.33*watch : 0.12*watch
        case .alert, .secured:
            p.elevation = 1
            p.alert = mode == .alert
            let beat = t.truncatingRemainder(dividingBy: 6.5)
            if p.alert && beat < 2.3 {
                p.bark = pow(max(0,sin(beat*10.5)),1.4)
            }
            p.size = 0.88 + p.bark*0.07
            p.yaw = 0.32 + 0.09*watch
            p.look = -p.yaw + 0.16*sin(t*2.4)
            p.sit = p.alert ? smooth((beat-3)/0.72)*smooth((6.3-beat)/0.68) : 1
            p.tilt = p.sit*0.1*watch
        }
        return p
    }

    private static func smooth(_ x: Double) -> Double {
        let v = max(0,min(1,x))
        return v*v*(3-2*v)
    }

    mutating func blend(from start: DogPose, progress: Double) {
        let amount = Self.smooth(progress)
        for key in [\Self.x, \.size, \.yaw, \.look, \.tilt, \.walk, \.sit, \.elevation] {
            self[keyPath:key] = start[keyPath:key] + amount*(self[keyPath:key]-start[keyPath:key])
        }
    }

    func frame(in area: CGSize) -> CGRect {
        let h = min(530,area.height*size,area.width*0.84)
        let bottom = elevation*(area.height-h)/2
        return CGRect(x: x*area.width-h*0.71, y: bottom, width: h*1.42, height:h).integral
    }

    func apply(to dog: GuardDog, clock: Double) {
        dog.pose(walk: walk, phase: phase, sit: sit, yaw: yaw, look: look, tilt: tilt,
                 bark: bark, happy: happy, alert: alert, time: clock)
    }
}

struct DogStage: NSViewRepresentable {
    let mode: DogMode
    func makeNSView(context: Context) -> DogViewport { DogViewport(frame:.zero) }
    func updateNSView(_ view: DogViewport, context: Context) { view.mode = mode }
}

final class DogViewport: NSView {
    private let dog = GuardDog()
    private let view = SCNView(frame:.zero)
    private var clock: Timer?
    private var started = CACurrentMediaTime()
    private var last: DogPose?
    private var previous: DogPose?
    var mode = DogMode.patrol {
        didSet {
            guard mode != oldValue else { return }
            previous = last
            started = CACurrentMediaTime()
            drawPose()
        }
    }

    override init(frame: NSRect) {
        super.init(frame:frame)
        view.scene = dog.scene
        view.pointOfView = dog.camera
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling2X
        view.preferredFramesPerSecond = 30
        addSubview(view)
    }
    required init?(coder: NSCoder) { nil }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        clock?.invalidate()
        guard window != nil else { return }
        started = CACurrentMediaTime()
        clock = Timer.scheduledTimer(withTimeInterval: 1/24, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.drawPose() }
        }
    }
    deinit { clock?.invalidate() }

    private func drawPose() {
        guard window?.isVisible == true, bounds.height > 1, bounds.width > 1 else { return }
        let now = CACurrentMediaTime()
        let seconds = now-started
        if previous == nil { view.alphaValue = min(1,seconds*4) }
        var pose = DogPose.pose(mode,time:seconds,in:bounds.size)
        if let previous, seconds < 0.44 { pose.blend(from: previous, progress: seconds/0.44) }
        let frame = pose.frame(in:bounds.size)
        if view.frame != frame { view.frame = frame }
        pose.apply(to: dog, clock: now)
        last = pose
    }
}
