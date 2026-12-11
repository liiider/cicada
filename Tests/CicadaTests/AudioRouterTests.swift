import AVFoundation
import Testing
@testable import Cicada

private final class NullStream: RecognitionStream, @unchecked Sendable {
    let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
    let results = AsyncThrowingStream<Recognition.Piece, Error> { $0.finish() }
    func append(_ buffer: AVAudioPCMBuffer) {}
    func finalize(through seconds: Double) async throws {}
    func finish() async {}
    func cancel() async {}
}

@Suite struct AudioRouterTests {
    private func second(_ value: Float) -> AVAudioPCMBuffer {
        let f = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
        let b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: 16000)!
        b.frameLength = 16000
        for i in 0..<16000 { b.floatChannelData![0][i] = value }
        return b
    }

    @Test func pauseSkipsAudioAndAppendsToTheSameRecording() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".m4a")
        let partial = AudioFileWriter.partial(file)
        defer { try? FileManager.default.removeItem(at: partial) }
        let router = AudioRouter()
        router.setRecording(file)
        router.attach(NullStream())
        let before = second(0.2)
        before.frameLength = 4000
        router.push(before)
        router.pauseInput()
        let pausedAt = Date()
        router.push(second(0.9))
        #expect(router.fedSeconds() == 0.25)
        try await Task.sleep(for: .seconds(1))
        router.resumeInput(after: Date().timeIntervalSince(pausedAt))
        let after = second(0.3)
        after.frameLength = 4000
        router.push(after)
        #expect(router.fedSeconds() == 0.5)
        router.setRecording(nil)
        let recorded = try AVAudioFile(forReading: partial)
        let duration = Double(recorded.length) / recorded.processingFormat.sampleRate
        #expect((0.5..<0.9).contains(duration))
    }

    @Test func voiceAfterLongReplay() {
        let router = AudioRouter()
        router.holdAudio(200)
        router.setVoiceCapture(true)
        router.attach(NullStream())
        for s in 0..<180 { router.push(second(Float(s) / 1000)) }
        _ = router.fedSeconds()
        router.attach(NullStream(), replaySeconds: 180)
        #expect(abs(router.fedSeconds() - 180) < 0.01)
        let last = router.voiceSamples(from: 170, to: 171)
        #expect(last != nil)
        #expect(abs((last?[8000] ?? 0) - 0.170) < 0.0001)
        router.push(second(0.5))
        #expect(router.voiceSamples(from: 180, to: 181)?[8000] == 0.5)
        #expect(router.voiceSamples(from: 10, to: 11) == nil)
    }
}
