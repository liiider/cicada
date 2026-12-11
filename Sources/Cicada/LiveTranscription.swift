import AVFoundation
import Foundation

final class LiveTranscriptionSocket: Sendable {
    private let task: URLSessionWebSocketTask

    init(task: URLSessionWebSocketTask) { self.task = task }

    func close() { task.cancel(with: .goingAway, reason: nil) }

    private func send(_ body: [String: Any]) async throws {
        let text = String(decoding: try JSONSerialization.data(withJSONObject: body), as: UTF8.self)
        try await task.send(.string(text))
    }

    private func receive() async throws -> [String: Any] {
        let data: Data
        switch try await task.receive() {
        case .string(let s): data = Data(s.utf8)
        case .data(let d): data = d
        @unknown default: throw LingClient.Failure.parse
        }
        guard let event = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw LingClient.Failure.parse }
        switch event["type"] as? String {
        case "error", "conversation.item.input_audio_transcription.failed": throw LingClient.Failure.network
        default: return event
        }
    }

    static func transcriptionSettings(language: String?, meeting: MeetingSpeechContext? = nil) -> [String: Any] {
        var settings: [String: Any] = ["model": OpenAIHearingMode.live.rawValue, "delay": meeting == nil ? "minimal" : "medium"]
        if let meeting {
            if !meeting.topic.isEmpty { settings["prompt"] = meeting.topic }
            if !meeting.keywords.isEmpty { settings["keywords"] = meeting.keywords }
        }
        if let language { settings["languages"] = [language.lowercased()] }
        return settings
    }

    func connect(language: String?, meeting: MeetingSpeechContext? = nil) async throws {
        let timeout = Task { try await Task.sleep(for: .seconds(8)); close() }
        defer { timeout.cancel() }
        try await withTaskCancellationHandler {
            do {
                task.resume()
                guard try await receive()["type"] as? String == "session.created" else { throw LingClient.Failure.parse }
                let input: [String: Any] = ["format": ["type": "audio/pcm", "rate": 24000],
                                            "transcription": Self.transcriptionSettings(language: language, meeting: meeting),
                                            "turn_detection": NSNull()]
                try await send(["type": "session.update", "session": ["type": "transcription", "audio": ["input": input]]])
                guard try await receive()["type"] as? String == "session.updated" else { throw LingClient.Failure.parse }
            } catch {
                close()
                if let status = (task.response as? HTTPURLResponse)?.statusCode, status >= 400 { throw LingClient.Failure.http(status) }
                throw error
            }
        } onCancel: { self.close() }
    }

    func transcribe(_ turn: LiveSpeechTurn, draft: @escaping @Sendable (String) -> Void) async throws -> (text: String, language: String?) {
        try await withTaskCancellationHandler {
            try await withThrowingTaskGroup(of: (String, String?).self) { group in
                group.addTask {
                    for await data in turn.audio {
                        try Task.checkCancellation()
                        try await self.send(["type": "input_audio_buffer.append", "audio": data.base64EncodedString()])
                    }
                    try Task.checkCancellation()
                    try await self.send(["type": "input_audio_buffer.commit"])
                    try await Task.sleep(for: .seconds(8))
                    throw LingClient.Failure.timeout
                }
                group.addTask {
                    var partial = ""
                    while !Task.isCancelled {
                        let event = try await self.receive()
                        switch event["type"] as? String {
                        case "conversation.item.input_audio_transcription.delta":
                            if let addition = event["delta"] as? String {
                                partial += addition
                                draft(partial)
                            }
                        case "conversation.item.input_audio_transcription.completed":
                            guard let text = event["transcript"] as? String else { throw LingClient.Failure.parse }
                            let language = (event["languages"] as? [[String: Any]])?.first?["code"] as? String
                            return (text, language)
                        default: continue
                        }
                    }
                    throw CancellationError()
                }
                group.addTask {
                    try await Task.sleep(for: .seconds(turn.maxLength + 9))
                    throw LingClient.Failure.timeout
                }
                defer { group.cancelAll() }
                do {
                    guard let result = try await group.next() else { throw LingClient.Failure.network }
                    return result
                } catch {
                    close()
                    throw error
                }
            }
        } onCancel: { self.close() }
    }
}

final class LiveSpeechTurn: @unchecked Sendable {
    let start: Double
    let maxLength: Double
    let audio: AsyncStream<Data>
    let closed: AsyncStream<Void>
    private let chunks: AsyncStream<Data>.Continuation
    private let closing: AsyncStream<Void>.Continuation
    private let lock = NSLock()
    private var samples: [Int16] = []

    init(start: Double, maxLength: Double = CloudSegmenter.maxLength) {
        self.start = start
        self.maxLength = maxLength
        (audio, chunks) = AsyncStream.makeStream()
        (closed, closing) = AsyncStream.makeStream()
    }

    func append(_ pcm: [Int16], converted: Data) {
        lock.withLock { samples.append(contentsOf: pcm) }
        if !converted.isEmpty { chunks.yield(converted) }
    }

    var seconds: Double { lock.withLock { Double(samples.count) / 16000 } }
    var pcm: [Int16] { lock.withLock { samples } }
    var wav: Data { CloudHearing.wav(pcm) }

    func finish() {
        chunks.finish()
        closing.finish()
    }
}

final class LiveTranscriptionStream: RecognitionStream, @unchecked Sendable {
    typealias Connect = @MainActor @Sendable () async throws -> LiveTranscriptionSocket
    let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true)!
    private let wireFormat = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 24000, channels: 1, interleaved: true)!
    private let converter = PCMConverter()
    let results: AsyncThrowingStream<Recognition.Piece, Error>
    private let output: AsyncThrowingStream<Recognition.Piece, Error>.Continuation
    private let turns: AsyncStream<LiveSpeechTurn>.Continuation
    private let worker: Task<Void, Never>
    private let lock = NSLock()
    private let meeting: Bool
    private var pending: [Int16] = []
    private var before: [Int16] = []
    private var frames = 0
    private var quiet = 0
    private var current: LiveSpeechTurn?
    private var ended = false

    init(languageHint: String? = nil, meeting: MeetingSpeechContext? = nil, connect: @escaping Connect, fallback: @escaping CloudStream.Hear,
         fallbackChanged: @escaping @MainActor @Sendable (Bool) -> Void) {
        self.meeting = meeting != nil
        (results, output) = AsyncThrowingStream.makeStream()
        let (input, turns) = AsyncStream.makeStream(of: LiveSpeechTurn.self)
        self.turns = turns
        worker = Task { [output] in
            var socket = try? await connect()
            var retry = ContinuousClock.now.advanced(by: .seconds(30))
            var usingFallback = socket == nil
            if usingFallback && !Task.isCancelled { await fallbackChanged(true) }
            defer { socket?.close(); output.finish() }
            for await turn in input {
                guard !Task.isCancelled else { break }
                if socket == nil, ContinuousClock.now >= retry {
                    socket = try? await connect()
                    retry = .now.advanced(by: .seconds(30))
                }
                var heard: CloudHeard?
                if let connection = socket {
                    do {
                        let result = try await connection.transcribe(turn) { text in
                            output.yield(.init(text: text, isFinal: false, start: turn.start,
                                               end: turn.start + turn.seconds, confidence: nil))
                        }
                        heard = CloudHearing.transcript(result.text, reported: result.language, hint: languageHint, target: nil, seconds: turn.seconds, meeting: meeting)
                        if usingFallback { usingFallback = false; await fallbackChanged(false) }
                    } catch {
                        guard !Task.isCancelled else { break }
                        connection.close()
                        socket = nil
                        retry = .now.advanced(by: .seconds(30))
                    }
                }
                if socket == nil {
                    if !usingFallback { usingFallback = true; await fallbackChanged(true) }
                    for await _ in turn.closed {}
                    guard !Task.isCancelled else { break }
                    heard = await fallback(turn.wav, turn.seconds)
                }
                guard !Task.isCancelled else { break }
                output.yield(.init(text: heard?.original ?? "", isFinal: true, start: turn.start,
                                   end: turn.start + turn.seconds, confidence: nil, language: heard?.lang,
                                   translation: heard?.translation, samples: meeting != nil ? turn.pcm : nil))
            }
        }
    }

    func append(_ buffer: AVAudioPCMBuffer) { append(buffer, speechThreshold: CloudSegmenter.threshold) }

    func append(_ buffer: AVAudioPCMBuffer, speechThreshold: Float) {
        guard let data = buffer.int16ChannelData, buffer.frameLength > 0 else { return }
        lock.withLock {
            guard !ended else { return }
            pending.append(contentsOf: UnsafeBufferPointer(start: data[0], count: Int(buffer.frameLength)))
            let size = 1600
            var i = 0
            while i + size <= pending.count {
                feed(Array(pending[i..<i + size]), threshold: speechThreshold)
                i += size
            }
            pending.removeFirst(i)
        }
    }

    private func feed(_ samples: [Int16], threshold: Float) {
        let loud = CloudSegmenter.rms(samples) >= threshold
        let start = frames
        frames += samples.count
        if current == nil {
            guard loud else {
                before.append(contentsOf: samples)
                let limit = meeting ? 4800 : 1600
                if before.count > limit { before.removeFirst(before.count - limit) }
                return
            }
            let turn = LiveSpeechTurn(start: Double(start - before.count) / 16000, maxLength: meeting ? CloudSegmenter.meetingMaxLength : CloudSegmenter.maxLength)
            current = turn
            turns.yield(turn)
            if !before.isEmpty { push(before, to: turn); before = [] }
        }
        guard let current else { return }
        push(samples, to: current)
        quiet = loud ? 0 : quiet + samples.count
        let seconds = current.seconds
        let pause = meeting ? CloudSegmenter.meetingPause : CloudSegmenter.pause
        if Double(quiet) >= pause * 16000 || seconds >= current.maxLength { commit() }
    }

    private func push(_ samples: [Int16], to turn: LiveSpeechTurn) {
        let count = AVAudioFrameCount(samples.count)
        guard let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else { return }
        pcm.frameLength = count
        samples.withUnsafeBufferPointer { pcm.int16ChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
        let converted = converter.convert(pcm, to: wireFormat)
        let data = converted.map { Data(bytes: $0.int16ChannelData![0], count: Int($0.frameLength) * 2) } ?? Data()
        turn.append(samples, converted: data)
    }

    private func commit() {
        current?.finish()
        current = nil
        quiet = 0
    }

    private func flush() {
        if let current, !pending.isEmpty {
            push(pending, to: current)
            frames += pending.count
            pending.removeAll(keepingCapacity: true)
        }
        commit()
    }

    func finalize(through seconds: Double) async throws {
        lock.withLock { flush() }
    }

    func finish() async {
        lock.withLock {
            guard !ended else { return }
            ended = true
            flush()
            turns.finish()
        }
        await worker.value
    }

    func cancel() async {
        worker.cancel()
        lock.withLock { ended = true; commit(); turns.finish() }
        output.finish()
    }
}
