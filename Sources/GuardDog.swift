import SceneKit

enum DogMode: String, CaseIterable {
    case patrol
    case checking
    case unclear
    case alert
    case secured
    case welcome

    var title: String {
        switch self {
        case .patrol: tr("Patrol", "Keşik")
        case .checking: tr("Checking", "Yoxlama")
        case .unclear: tr("Waiting", "Gözləmə")
        case .alert: tr("Alert", "Həyəcan")
        case .secured: tr("Guarding", "Qapı bağlı")
        case .welcome: tr("Welcome", "Qarşılama")
        }
    }

    var gated: Bool { self == .alert || self == .secured }
    var color: NSColor {
        switch self {
        case .patrol: return .systemYellow
        case .checking, .unclear: return .systemBlue
        case .alert, .secured: return .systemRed
        case .welcome: return .systemGreen
        }
    }
}

private typealias V = SCNVector3
private typealias Ring = (Double, Double, Double, Double)

private extension SCNNode {
    @discardableResult
    func child(_ x: Double = 0, _ y: Double = 0, _ z: Double = 0) -> SCNNode {
        let n = SCNNode()
        n.position = V(x,y,z)
        addChildNode(n)
        return n
    }

    // Each section describes axis position, centre offset and two radii.
    @discardableResult
    func loft(_ mat: SCNMaterial, _ rings: [Ring], forward: Bool = false, sides: Int = 10) -> SCNNode {
        var vertices = [V](), normals = [V]()
        func point(_ row: Int, _ i: Int) -> SIMD3<Float> {
            let (a,c,w,r) = rings[row]
            let t = Double(i) * 2 * .pi / Double(sides)
            let u = Float(w * sin(t)), v = Float(c + r * cos(t))
            return forward ? SIMD3(u,v,Float(a)) : SIMD3(u,Float(a),v)
        }
        func triangle(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>) {
            let cross = simd_cross(b-a,c-a)
            guard simd_length_squared(cross) > 1e-14 else { return }
            let normal = V(simd_normalize(cross))
            vertices += [V(a),V(b),V(c)]
            normals += [normal,normal,normal]
        }
        for row in 1..<rings.count {
            for i in 0..<sides {
                let a = point(row-1,i), b = point(row-1,i+1)
                let c = point(row,i), d = point(row,i+1)
                if forward { triangle(a,c,b); triangle(b,c,d) }
                else { triangle(a,b,c); triangle(b,d,c) }
            }
        }
        let faces = SCNGeometryElement(indices: (0..<vertices.count).map(Int32.init), primitiveType: .triangles)
        let n = child()
        n.geometry = SCNGeometry(sources: [.init(vertices: vertices), .init(normals: normals)], elements: [faces])
        n.geometry?.materials = [mat]
        return n
    }

    @discardableResult
    func oval(_ mat: SCNMaterial, _ x: Double, _ y: Double, _ z: Double,
              _ w: Double, _ h: Double, _ d: Double) -> SCNNode {
        let n = child(x,y,z)
        let ball = SCNSphere(radius: 1)
        ball.segmentCount = 16
        ball.materials = [mat]
        n.geometry = ball
        n.scale = V(w,h,d)
        return n
    }

    func link(_ y: Double, _ z: Double, _ endY: Double, _ endZ: Double) {
        position = V(0,y,z)
        eulerAngles.x = atan2(endZ-z,endY-y)
        scale.y = hypot(endY-y,endZ-z)
    }
}

private func paint(_ rgb: Int, glow: Double = 0) -> SCNMaterial {
    let m = SCNMaterial()
    let color = NSColor(srgbRed: Double(rgb >> 16)/255, green: Double((rgb >> 8)&255)/255,
                        blue: Double(rgb&255)/255, alpha: 1)
    m.diffuse.contents = color
    m.lightingModel = .blinn
    m.specular.contents = NSColor(white: 0.08, alpha: 1)
    m.shininess = 0.5
    if glow > 0 { m.emission.contents = color; m.emission.intensity = glow }
    return m
}

// Model faces +Z. All joints are posed from a shared clock, including the shadow and paws.
final class GuardDog {
    let scene = SCNScene()
    let camera = SCNNode()
    private let dog = SCNNode()
    private let trunk = SCNNode(), shoulders = SCNNode(), head = SCNNode(), jaw = SCNNode()
    private let tail = SCNNode()
    private var eyes = [SCNNode](), ears = [SCNNode]()
    private let fur = paint(0x293344), dark = paint(0x141a24), tan = paint(0xbc6434)
    private let gold = paint(0xf3ab5a), nose = paint(0x080a10), ivory = paint(0xffedc0)
    private let collar = paint(0x28dab3, glow: 0.23)
    private let ruby = paint(0xf83c2a, glow: 0.48)
    private var band = SCNNode()
    private struct Leg {
        let side: Double
        let front: Bool
        let thigh, shin, ankle, paw: SCNNode
    }
    private var legs = [Leg]()

    init() {
        let root = scene.rootNode
        root.addChildNode(camera)
        camera.camera = SCNCamera()
        camera.camera?.usesOrthographicProjection = true
        camera.camera?.orthographicScale = 1.76
        camera.position = V(0,2.52,9)
        camera.look(at: V(0,1.48,0))
        func light(_ color: Int, _ intensity: Double, _ position: V?) {
            let n = root.child()
            let l = SCNLight()
            l.type = position == nil ? .ambient : .directional
            l.color = paint(color).diffuse.contents ?? NSColor.white
            l.intensity = intensity
            if let position { n.position = position; n.look(at: V(0,0,0)) }
            n.light = l
        }
        light(0xcddfff, 450, nil)
        light(0xfff4de, 920, V(-3,5,4))
        light(0x99daff, 1350, V(2,3,-4))
        light(0xffad77, 480, V(4,1,2))
        scene.background.contents = NSColor.clear
        root.addChildNode(dog)
        dog.addChildNode(trunk)
        dog.addChildNode(shoulders)
        shoulders.addChildNode(head)
        head.addChildNode(jaw)
        dog.addChildNode(tail)
        body()
        face()
        for side in [-1.0,1] {
            for front in [true,false] { leg(side,front) }
        }
        for i in 0..<7 {
            let f = Double(i)/7
            let shade = paint(0x060910)
            shade.transparency = 0.065 + f * 0.06
            shade.writesToDepthBuffer = false
            dog.oval(shade,0,-0.005,0,0.69-f*0.42,0.009,1.68-f*0.75)
        }
    }

    private func body() {
        trunk.loft(dark, [(-1.09,0,0,0),(-0.95,0.02,0.28,0.32),(-0.69,0.03,0.35,0.41),
                          (-0.30,0.04,0.29,0.32),(0.14,-0.02,0.34,0.40),(0.51,-0.03,0.42,0.54),
                          (0.78,0.03,0.38,0.47),(0.96,0.04,0.22,0.30),(1.01,0.04,0,0)], forward:true)
        trunk.loft(fur, [(-1.04,0.12,0,0),(-0.72,0.26,0.24,0.19),(-0.22,0.26,0.22,0.14),
                         (0.50,0.26,0.32,0.26),(0.83,0.27,0,0)],forward:true)
        shoulders.loft(fur, [(-0.39,0.15,0,0),(-0.13,0.15,0.36,0.34),(0.24,0.10,0.40,0.41),
                             (0.58,0.22,0.32,0.33),(0.91,0.34,0.26,0.27),(1.06,0.36,0,0)])
        for side in [-1.0,1] {
            let chest = shoulders.loft(tan, [(-0.28,0.42,0,0),(-0.06,0.46,0.115,0.055),
                                             (0.22,0.46,0.13,0.07),(0.4,0.44,0,0)])
            chest.position.x = side * 0.115
            chest.eulerAngles.z = -side*0.22
        }
        let collarBase = shoulders.child(0,0.52,0.205)
        collarBase.eulerAngles.x = 0.34
        collarBase.loft(nose, [(-0.112,0,0.32,0.33),(-0.095,0,0.385,0.391),
                              (0.096,0,0.368,0.364),(0.11,0,0.298,0.305)],sides:20)
        band = collarBase.loft(collar, [(-0.07,0,0.393,0.40),(0.07,0,0.38,0.38)],sides:20)
        for i in 0..<10 {
            let a = Double(i)*Double.pi/5
            collarBase.oval(ivory,0.384*sin(a),0,0.384*cos(a),0.031,0.031,0.031)
        }
        let badge = shoulders.child(0,0.245,0.588)
        badge.oval(nose,0,0,0,0.118,0.132,0.035)
        badge.oval(gold,0,0,0.019,0.106,0.12,0.03)
        badge.oval(dark,0,-0.019,0.048,0.047,0.031,0.008)
        for i in -1...1 { badge.oval(dark,Double(i)*0.042,0.04-Double(abs(i))*0.014,0.049,0.014,0.02,0.008) }
        tail.loft(dark, [(0,0,0.116,0.11),(0.26,-0.07,0.085,0.084),(0.54,-0.08,0.065,0.06),
                         (0.82,0.04,0.048,0.04),(1.01,0.19,0,0)])
    }

    private func face() {
        head.loft(fur, [(-0.41,-0.02,0,0),(-0.32,0.01,0.29,0.3),(-0.16,0.015,0.42,0.4),
                        (0.02,0,0.455,0.418),(0.22,-0.01,0.405,0.378),(0.36,-0.05,0.28,0.26),
                        (0.428,-0.095,0,0)],sides:12)
        let amber = paint(0xffad1b,glow:0.52)
        for side in [-1.0,1] {
            let ear = head.child(side*0.265,0.24,-0.098)
            ear.eulerAngles.z = -side*0.32
            ear.loft(dark, [(-0.11,0,0,0),(0.02,-0.01,0.195,0.154),(0.21,0.008,0.15,0.111),
                            (0.54,0.022,0.043,0.038),(0.617,0.04,0,0)],sides:7)
            ear.loft(paint(0x935242), [(0.03,0.14,0,0),(0.14,0.113,0.109,0.03),
                                       (0.48,0.078,0,0)],sides:5)
            ears.append(ear)
            let cheek = head.loft(tan, [(-0.36,0.19,0,0),(-0.24,0.224,0.168,0.169),
                                        (-0.08,0.218,0.144,0.165),(0.002,0.244,0,0)])
            cheek.position.x = side*0.235
            let eye = head.child(side*0.218,0.047,0.366)
            eye.eulerAngles.y = side*0.42
            eye.eulerAngles.z = side*0.29
            eye.oval(nose,0,0,0,0.155,0.088,0.051)
            eye.oval(amber,0,-0.005,0.032,0.088,0.055,0.036)
            eye.oval(nose,-side*0.011,0,0.061,0.033,0.046,0.017)
            eye.oval(ivory,-0.021,0.014,0.078,0.012,0.012,0.004)
            eyes.append(eye)
            let brow = head.child(side*0.229,0.118,0.344)
            brow.eulerAngles.z = side*0.42
            brow.eulerAngles.y = side*0.46
            brow.oval(dark,0,0,0,0.194,0.078,0.086)
            brow.oval(tan,-side*0.012,0.056,0.034,0.12,0.056,0.06)
            head.oval(tan,side*0.104,-0.199,0.554,0.157,0.125,0.225)
        }
        head.loft(dark, [(0.23,-0.09,0,0),(0.38,-0.077,0.24,0.172),(0.57,-0.117,0.20,0.122),
                         (0.743,-0.129,0.175,0.095),(0.8,-0.138,0,0)],forward:true)
        head.loft(nose, [(-0.262,0.766,0,0),(-0.178,0.77,0.152,0.112),
                         (-0.073,0.76,0.18,0.112),(-0.04,0.73,0.105,0.072),(0,0.73,0,0)])
        for side in [-1.0,1] {
            head.oval(nose,side*0.098,-0.119,0.862,0.042,0.026,0.012)
            head.oval(dark,side*0.112,-0.27,0.525,0.135,0.055,0.243)
        }
        jaw.position = V(0,-0.26,0.185)
        jaw.oval(dark,0,-0.084,0.261,0.212,0.10,0.316)
        jaw.oval(nose,0,-0.026,0.25,0.197,0.07,0.311)
        jaw.oval(paint(0xc74951),0,0.022,0.31,0.132,0.035,0.219)
        for side in [-1.0,1] {
            let tooth = head.loft(ivory, [(-0.415,0.619,0,0),(-0.298,0.65,0.046,0.048),(-0.26,0.64,0,0)],sides:7)
            tooth.position.x = side*0.163
            let lower = jaw.loft(ivory, [(-0.049,0.37,0.035,0.036),(0.074,0.405,0,0)],sides:7)
            lower.position.x = side*0.165
        }
    }

    private func leg(_ side: Double, _ front: Bool) {
        let root = dog.child(side * (front ? 0.25 : 0.282))
        let r = front ? 0.17 : 0.21
        let thigh = root.loft(fur, [(-0.34,0,0,0),(0,0,r,r*1.3),(0.37,0,r,r*1.39),
                                    (0.83,0,r*0.71,r*0.76),(1.16,0,0,0)])
        let shin = root.loft(front ? tan : dark, [(-0.13,0,0,0),(0,0,0.108,0.121),(0.38,0,0.103,0.108),
                                                  (1,0,0.075,0.083),(1.15,0,0,0)])
        let ankle = root.loft(tan, [(-0.23,0,0,0),(0,0,0.08,0.087),(1,0,0.067,0.073),(1.22,0,0,0)])
        let paw = root.child()
        paw.oval(tan,0,0.088,0.054,0.126,0.098,0.174)
        for i in -1...1 {
            let x = Double(i)*0.075, z = 0.173-Double(abs(i))*0.03
            paw.oval(tan,x,0.063,z,0.053,0.063,0.104)
            paw.oval(nose,x,0.035,z+0.089,0.024,0.029,0.043)
        }
        legs.append(Leg(side: side, front: front, thigh: thigh, shin: shin, ankle: ankle, paw: paw))
    }

    // Solve the two long bones against a planted paw, bending elbows and knees oppositely.
    private func step(_ leg: Leg, _ phase: Double, _ weight: Double, _ sit: Double, _ lean: Double,
                      _ height: Double, _ rearZ: Double, _ rearY: Double) {
        let p = (phase + (leg.front ? 0.17 : 0) + (leg.side > 0 ? 0.5 : 0)).truncatingRemainder(dividingBy: 1)
        let lift = p < 0.6 ? 0 : sin((p-0.6) * .pi/0.4)
        let stride = p < 0.6 ? 1-p/0.3 : -cos((p-0.6) * .pi/0.4)
        let z = leg.front ? 0.62 + lean : rearZ
        let y = leg.front ? height : rearY
        let pawZ = (leg.front ? 0.69 + 0.11*sit + lean*0.44 : -0.74 + 0.53*sit) + 0.298*stride*weight
        let pawY = lift * weight * 0.184
        leg.paw.position = V(0,pawY,pawZ)
        let hockY = pawY + (leg.front ? 0.24 : 0.38 - 0.23*sit)
        let hockZ = pawZ - (leg.front ? 0.044 : 0.14 + 0.052*sit)
        let dz = hockZ-z, dy = hockY-y, len = max(0.001, hypot(dz,dy))
        let bone = leg.front ? 0.554 : 0.563
        let bend = sqrt(max(0,bone*bone-len*len/4)) * (leg.front ? -1 : 1)
        let kneeZ = (z + hockZ)/2 - dy/len*bend
        let kneeY = (y + hockY)/2 + dz/len*bend
        leg.thigh.link(y,z,kneeY,kneeZ)
        leg.shin.link(kneeY,kneeZ,hockY,hockZ)
        leg.ankle.link(hockY,hockZ,pawY+0.072,pawZ)
    }

    func pose(walk: Double, phase: Double, sit: Double, yaw: Double, look: Double,
              tilt: Double, bark: Double, happy: Bool, alert: Bool, time: Double) {
        let lean = bark*0.14
        let bob = 0.014*sin(time*2.7) + 0.032*walk*sin(phase*4*Double.pi)
        let frontY = 1.256 + bob - 0.035*sit - lean
        let rearY = 1.25 - 0.864*sit - bob*0.52
        let rearZ = -0.70 + 0.29*sit
        dog.eulerAngles.y = yaw
        trunk.position = V(0,(frontY+rearY)/2,(rearZ+0.62+lean)/2)
        trunk.eulerAngles.x = -atan2(frontY-rearY,0.62+lean-rearZ)
        shoulders.position = V(0,frontY,0.62+lean)
        head.position = V(0,0.86 + 0.05*sit + 0.026*walk*cos(phase*4*Double.pi),
                          0.38+lean-0.08*sit)
        head.eulerAngles = V(-0.09+0.08*walk-0.115*bark+0.02*sin(time*2.7),look,tilt)
        jaw.eulerAngles.x = 0.088 + 0.64*bark + (happy ? 0.29 : 0)
        let blink = max(0,1-abs(time.truncatingRemainder(dividingBy:3.8)-3.42)*15)
        for (i, eye) in eyes.enumerated() {
            eye.scale.y = 1-0.98*blink
            ears[i].eulerAngles.x = -0.48*bark + 0.06*sin(time*3+Double(i)) - (happy ? 0.34 : 0)
        }
        tail.position = V(0,rearY+0.12,rearZ-0.28)
        let wag = sin(time*(happy ? 17 : 4))*(happy ? 0.91 : 0.24)
        tail.eulerAngles = V(-1.74 + 0.38*sit + (happy ? 0.73 : 0),wag - sit*0.58,0)
        band.geometry?.firstMaterial = alert ? ruby : collar
        for part in legs { step(part,phase,walk,sit,lean,frontY,rearZ,rearY) }
    }
}
