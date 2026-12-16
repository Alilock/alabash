import AVFoundation
import CoreImage
import Accelerate

final class Camera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let queue = DispatchQueue(label: "local.alabash.camera")
    private let session = AVCaptureSession()
    private lazy var matcher = FaceMatcher()
    private var callback: ((FaceScan) -> Void)?
    private var frames = 0
    private var samples: [FaceProfile] = []
    private var enrolling = false
    private var retryUnclear = false
    private var waitingForFace = false
    var authorization: AVAuthorizationStatus { AVCaptureDevice.authorizationStatus(for: .video) }

    func requestAccess() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }

    func capture(enrolling: Bool = false, retryUnclear: Bool = false, completion: @escaping (FaceScan) -> Void) {
        queue.async { [self] in
            guard authorization == .authorized,
                  matcher != nil else { completion(.unavailable); return }
            if session.inputs.isEmpty {
                let output = AVCaptureVideoDataOutput()
                guard let device = AVCaptureDevice.default(for: .video),
                      let input = try? AVCaptureDeviceInput(device: device),
                      session.canAddInput(input) else { completion(.unavailable); return }
                session.addInput(input)
                guard session.canAddOutput(output) else {
                    session.removeInput(input)
                    completion(.unavailable)
                    return
                }
                if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
                output.alwaysDiscardsLateVideoFrames = true
                output.setSampleBufferDelegate(self, queue: queue)
                session.addOutput(output)
            }
            self.enrolling = enrolling
            self.retryUnclear = retryUnclear
            waitingForFace = false
            frames = 0
            callback = completion
            session.startRunning()
            if !session.isRunning { finish(.unavailable) }
        }
    }

    func cancel() {
        queue.async { [self] in
            callback = nil
            finish(.unavailable)
        }
    }

    private func finish(_ scan: FaceScan) {
        let result = callback
        callback = nil
        samples.removeAll()
        if session.isRunning { session.stopRunning() }
        result?(scan)
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard callback != nil else { return }
        frames += 1
        guard frames >= 4, frames % (enrolling || waitingForFace ? 4 : 2) == 0 else { return }
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { finish(.unavailable); return }
        do {
            let image = CIImage(cvPixelBuffer: buffer)
            guard let sample = try matcher?.profile(image) else {
                samples.removeAll()
                guard !waitingForFace, frames >= (enrolling ? 64 : 14) else { return }
                if retryUnclear, try matcher?.hasPerson(image) == true {
                    waitingForFace = true
                    callback?(.unclear)
                } else { finish(.noFace) }
                return
            }
            if let first = samples.first, !first.matches(sample) {
                if !retryUnclear { finish(.noFace); return }
                samples.removeAll()
                if !waitingForFace {
                    waitingForFace = true
                    callback?(.unclear)
                }
            }
            samples.append(sample)
            if samples.count == (enrolling ? 6 : 2) {
                let sum = samples.dropFirst().reduce(samples[0].vector) { vDSP.add($0, $1.vector) }
                finish(FaceProfile(sum).map(FaceScan.face) ?? .unavailable)
            }
        } catch { finish(.unavailable) }
    }
}
