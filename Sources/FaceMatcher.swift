import Accelerate
import CoreML
import Vision
import CoreImage

struct FaceProfile {
    let vector: [Float]

    init?(_ values: [Float]) {
        let norm = sqrt(vDSP.sumOfSquares(values))
        guard values.count == 128, norm.isFinite, norm > 0 else { return nil }
        vector = vDSP.divide(values, norm)
    }

    func matches(_ sample: FaceProfile) -> Bool {
        vector.count == sample.vector.count && vDSP.dot(vector, sample.vector) >= 0.48
    }
}

enum FaceScan {
    case face(FaceProfile)
    case unclear
    case noFace
    case unavailable

    func matches(_ owner: FaceProfile) -> Bool {
        guard case .face(let sample) = self else { return false }
        return owner.matches(sample)
    }
}

final class FaceMatcher {
    private var faceInFrame = false

    func hasPerson(_ image: CIImage) throws -> Bool {
        if faceInFrame { return true }
        // A bowed head or phone can hide every landmark. Presence only delays a bark.
        let request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .fast
        try VNImageRequestHandler(ciImage: image).perform([request])
        guard let mask = request.results?.first?.pixelBuffer else { return true }
        let silhouette = CIImage(cvPixelBuffer: mask)
        let average = silhouette.applyingFilter("CIAreaAverage",
            parameters: [kCIInputExtentKey: CIVector(cgRect: silhouette.extent)])
        var coverage: UInt8 = 0
        context.render(average, toBitmap: &coverage, rowBytes: 1, bounds: average.extent,
                       format: .R8, colorSpace: nil)
        return coverage > 15
    }

    private let model: MLModel
    private let context = CIContext()
    private let buffer: CVPixelBuffer

    init?(url: URL? = Bundle.main.url(forResource: "SFace", withExtension: "mlmodelc")) {
        var pixels: CVPixelBuffer?
        guard let url, let model = try? MLModel(contentsOf: url),
              CVPixelBufferCreate(nil, 112, 112, kCVPixelFormatType_32BGRA, nil, &pixels) == kCVReturnSuccess,
              let pixels else { return nil }
        self.model = model
        buffer = pixels
    }

    func profile(_ image: CIImage) throws -> FaceProfile? {
        let request = VNDetectFaceLandmarksRequest()
        try VNImageRequestHandler(ciImage: image).perform([request])
        let faces = (request.results ?? []).filter { $0.boundingBox.height >= 0.16 }
        faceInFrame = !faces.isEmpty
        guard faces.count == 1,
              abs(faces[0].yaw?.doubleValue ?? 0) < 0.9,
              abs(faces[0].pitch?.doubleValue ?? 0) < 0.52,
              let points = faces[0].landmarks,
              let transform = alignment(points, size: image.extent.size) else { return nil }
        context.render(image.transformed(by: transform), to: buffer, bounds: CGRect(x: 0, y: 0, width: 112, height: 112),
                       colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        let input = try MLDictionaryFeatureProvider(dictionary: ["face": MLFeatureValue(pixelBuffer: buffer)])
        let result = try model.prediction(from: input)
        guard let output = result.featureValue(for: "fc1")?.multiArrayValue else { return nil }
        return FaceProfile((0..<output.count).map { output[$0].floatValue })
    }

    // Fit the five SFace landmarks in Core Image's bottom-left coordinate system.
    private func alignment(_ points: VNFaceLandmarks2D, size: CGSize) -> CGAffineTransform? {
        typealias Point = SIMD2<Double>
        func center(_ region: VNFaceLandmarkRegion2D?) -> Point? {
            guard let pts = region?.pointsInImage(imageSize: size), !pts.isEmpty else { return nil }
            return pts.reduce(Point.zero) { $0 + Point($1.x, $1.y) } / Double(pts.count)
        }
        guard let eye1 = center(points.leftEye), let eye2 = center(points.rightEye),
              let nose = points.noseCrest?.pointsInImage(imageSize: size).min(by: { $0.y < $1.y }),
              let lips = points.outerLips?.pointsInImage(imageSize: size).sorted(by: { $0.x < $1.x }),
              let left = lips.first, let right = lips.last else { return nil }
        let eyes = [eye1, eye2].sorted { $0.x < $1.x }
        let source = eyes + [Point(nose.x, nose.y), Point(left.x, left.y), Point(right.x, right.y)]
        let target = [Point(38.295,60.304), Point(73.532,60.499), Point(56.025,40.263),
                      Point(41.549,19.635), Point(70.730,19.796)]
        let from = source.reduce(.zero, +) / 5
        let to = target.reduce(.zero, +) / 5
        var scale = Point.zero
        var sum = 0.0
        for (s, t) in zip(source, target) {
            let u = s - from, v = t - to
            scale += Point(simd_dot(u, v), u.x * v.y - u.y * v.x)
            sum += simd_length_squared(u)
        }
        guard sum > 0 else { return nil }
        let a = scale.x / sum, b = scale.y / sum
        return CGAffineTransform(a: a, b: b, c: -b, d: a,
                                 tx: to.x - a * from.x + b * from.y, ty: to.y - b * from.x - a * from.y)
    }
}
