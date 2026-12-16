import SwiftUI

struct FrostedGlass: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let glass = NSVisualEffectView()
        glass.material = .hudWindow
        glass.blendingMode = .behindWindow
        glass.state = .active
        return glass
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

struct IronGate: View {
    let alert: Bool
    var progress = 1.0
    private var signal: Color { alert ? Color(red:1,green:0.28,blue:0.16) : mint }

    var body: some View {
        ZStack {
            Color.black.opacity(0.47)
            RadialGradient(colors:[signal.opacity(0.29), Color.black.opacity(0.52)],
                           center:.center,startRadius:5,endRadius:575)
            GeometryReader { space in
                ForEach([false,true], id: \.self) { right in
                    gatePanel.scaleEffect(x:right ? -1:1,y:1)
                        .offset(x:(1-progress)*space.size.width*(right ? 0.5 : -0.5))
                }
            }
            LinearGradient(stops:[.init(color:.black.opacity(0.83), location:0),
                                  .init(color:.clear,location:0.32), .init(color:.clear,location:0.56),
                                  .init(color:.black.opacity(0.94),location:1)], startPoint:.top,endPoint:.bottom)
        }.clipped()
    }

    private var gatePanel: some View {
        Canvas { ctx, size in
            let w = size.width/2, h = size.height
            let count = max(3,Int(w/83))
            let gap = w/CGFloat(count)
            let bar = min(24,gap*0.23)
            let dark = Color(red:0.028,green:0.043,blue:0.056)
            let edge = Color(red:0.31,green:0.36,blue:0.41)
            let metal = Color(red:0.096,green:0.126,blue:0.156)
            let steel = Gradient(stops:[.init(color:.black,location:0),.init(color:metal,location:0.14),
                                        .init(color:edge,location:0.29),.init(color:metal,location:0.42),
                                        .init(color:dark,location:0.82),.init(color:signal.opacity(0.49),location:1)])
            func beam(_ rect: CGRect, vertical: Bool) {
                let end = CGPoint(x:vertical ? rect.maxX:rect.minX, y:vertical ? rect.minY:rect.maxY)
                ctx.fill(Path(rect.offsetBy(dx:4,dy:4)),with:.color(.black.opacity(0.34)))
                ctx.fill(Path(rect),with:.linearGradient(steel,startPoint:rect.origin,endPoint:end))
            }
            func rivet(_ x: CGFloat,_ y: CGFloat) {
                let disk = CGRect(x:x-4,y:y-4,width:8,height:8)
                ctx.fill(Path(ellipseIn:disk),with:.linearGradient(Gradient(colors:[edge,.black]),
                    startPoint:disk.origin,endPoint:CGPoint(x:x,y:y+4)))
            }
            for i in 0..<count {
                let x = gap*(CGFloat(i)+0.5)
                beam(CGRect(x:x-bar/2,y:0,width:bar,height:h),vertical:true)
            }
            for y in [h*0.19, h*0.74] {
                beam(CGRect(x:0,y:y-16,width:w,height:32),vertical:false)
                ctx.fill(Path(CGRect(x:0,y:y-8,width:w,height:17)),with:.color(metal))
                for i in 0..<count { rivet(gap*(CGFloat(i)+0.5),y) }
            }
            let seam = min(33,gap*0.32)
            beam(CGRect(x:w-seam,y:0,width:seam,height:h),vertical:true)
            ctx.fill(Path(CGRect(x:w-seam+4,y:0,width:seam-7,height:h)),with:.color(dark))
            for y in stride(from:32.0,to:h,by:72.0) { rivet(w-seam/2,y) }
            let pad = CGRect(x:w-seam-125,y:h*0.19-12,width:124,height:24)
            ctx.fill(Path(pad),with:.color(dark))
            for i in 0..<6 {
                let x = pad.minX+CGFloat(i)*19+2
                var slash = Path()
                slash.move(to:CGPoint(x:x,y:pad.maxY))
                slash.addLine(to:CGPoint(x:x+11,y:pad.minY))
                slash.addLine(to:CGPoint(x:x+21,y:pad.minY))
                slash.addLine(to:CGPoint(x:x+10,y:pad.maxY))
                slash.closeSubpath()
                ctx.fill(slash,with:.color(signal.opacity(0.85)))
            }
        }
    }
}

struct GateBackdrop: View {
    let mode: DogMode
    @State private var closed = false
    var body: some View {
        ZStack {
            FrostedGlass()
            IronGate(alert:mode == .alert,progress:closed ? 1:0)
        }
        .onAppear { withAnimation(.easeOut(duration:0.42)) { closed = true } }
    }
}
