import AVFoundation
import Combine
import CoreMedia
import SwiftUI
import UIKit
import Vision

@MainActor
enum PetalOptics {
    static var live: Bool { AVCaptureDevice.default(for: .video) != nil }
}

enum PetalPips {
    static let seeds: [(code: String, name: String)] = [
        ("8076800195057", "Spaghetti"),
        ("7613035974685", "Hepar"),
        ("8000500310427", "Rocher")
    ]
}

@MainActor
final class PetalBloomCam: NSObject, ObservableObject {
    @Published var lastCode: String?
    @Published var closed = false
    let layer = AVCaptureVideoPreviewLayer()
    private let session = AVCaptureSession()
    private let frames = AVCaptureVideoDataOutput()
    private let pipe = DispatchQueue(label: "petal.bloom.frames")
    private var sink: BloomFrameSink?
    private var cool = false

    func wake() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            spin()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] ok in
                Task { @MainActor in
                    if ok { self?.spin() } else { self?.closed = true }
                }
            }
        default:
            closed = true
        }
    }

    func sleep() {
        if session.isRunning { session.stopRunning() }
    }

    private func spin() {
        guard session.inputs.isEmpty else {
            if !session.isRunning {
                DispatchQueue.global(qos: .userInitiated).async { [session] in session.startRunning() }
            }
            return
        }
        session.beginConfiguration()
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            closed = true
            return
        }
        session.addInput(input)
        frames.alwaysDiscardsLateVideoFrames = true
        frames.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        let sink = BloomFrameSink { [weak self] code in
            Task { @MainActor in self?.taste(code) }
        }
        self.sink = sink
        frames.setSampleBufferDelegate(sink, queue: pipe)
        guard session.canAddOutput(frames) else {
            session.commitConfiguration()
            closed = true
            return
        }
        session.addOutput(frames)
        session.commitConfiguration()
        layer.session = session
        layer.videoGravity = .resizeAspectFill
        DispatchQueue.global(qos: .userInitiated).async { [session] in session.startRunning() }
    }

    private func taste(_ code: String) {
        guard !cool else { return }
        cool = true
        lastCode = code
        Task {
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            self.cool = false
        }
    }
}

final class BloomFrameSink: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    private let taste: (String) -> Void
    private var busy = false
    init(taste: @escaping (String) -> Void) { self.taste = taste }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard !busy, let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        busy = true
        let req = VNDetectBarcodesRequest { [weak self] request, _ in
            let mark = (request.results as? [VNBarcodeObservation])?.compactMap(\.payloadStringValue).first
            if let mark { self?.taste(mark) }
            self?.busy = false
        }
        req.symbologies = [.ean13, .ean8, .qr]
        try? VNImageRequestHandler(cvPixelBuffer: pixels, orientation: .right).perform([req])
    }
}

struct PetalLens: UIViewRepresentable {
    let cam: PetalBloomCam
    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .black
        cam.layer.frame = v.bounds
        v.layer.addSublayer(cam.layer)
        return v
    }
    func updateUIView(_ uiView: UIView, context: Context) {
        cam.layer.frame = uiView.bounds
    }
}
