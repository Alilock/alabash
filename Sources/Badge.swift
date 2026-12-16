import SwiftUI

let mint = Color(red: 0.47, green: 0.95, blue: 0.73)
let ink = Color(red: 0.045, green: 0.061, blue: 0.071)

struct Watchdog: View {
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 200, y: size.height / 200)
            func facet(_ rgb: Int, _ points: [CGPoint]) {
                let color = Color(red: Double(rgb >> 16) / 255, green: Double(rgb >> 8 & 255) / 255,
                                  blue: Double(rgb & 255) / 255)
                var path = Path()
                path.addLines(points)
                path.closeSubpath()
                context.fill(path, with: .color(color))
            }
            for side in [1, -1] {
                func p(_ x: Int, _ y: Int) -> CGPoint { CGPoint(x: 100 + side * x, y: y) }
                facet(0x475461, [p(29,60), p(75,7), p(79,65), p(66,103)])
                facet(0x111921, [p(43,64), p(70,24), p(67,84)])
                facet(0x7AF2BA, [p(42,149), p(43,171), p(0,194), p(0,165)])
                facet(0x303C49, [p(0,39), p(40,48), p(71,85), p(62,129), p(22,171), p(0,180)])
                facet(0x1A242E, [p(0,39), p(23,78), p(71,85), p(52,137), p(0,168)])
                facet(0xE8A662, [p(62,111), p(54,140), p(15,171), p(11,124), p(43,121)])
                facet(0xF4B36E, [p(17,82), p(29,69), p(47,75), p(46,82)])
                facet(0x080E14, [p(11,89), p(54,85), p(32,107), p(21,105)])
                facet(0x7AF2BA, [p(20,92), p(45,89), p(33,99), p(25,99)])
                facet(0x394452, [p(0,74), p(21,119), p(0,135)])
                facet(0x121B24, [p(0,138), p(33,149), p(17,173), p(0,178)])
                facet(0xFFE1AD, [p(0,124), p(17,118), p(34,139), p(30,155), p(14,160), p(0,153)])
                facet(0x0A1119, [p(0,124), p(17,126), p(13,138), p(0,146)])
                facet(0x586675, [p(0,125), p(13,127), p(0,130)])
            }
        }.aspectRatio(1, contentMode: .fit)
    }
}
