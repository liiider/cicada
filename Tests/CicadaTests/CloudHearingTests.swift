import AVFoundation
import Foundation
import Testing
@testable import Cicada

struct CloudHearingTests {
    @Test func parsesMingReplies() {
        let h = CloudHearing.parse("LANG: en\nORIGINAL: Hello there.\nTRANSLATION: 你好。", target: "zh-CN", hint: nil, seconds: 0)
        #expect(h == CloudHeard(lang: "en", original: "Hello there.", translation: "你好。"))
        #expect(CloudHearing.parse("作为一个人工智能语言模型，这个问题超出我目前的学习范围了", target: "zh-CN", hint: nil, seconds: 0) == nil)
        #expect(CloudHearing.parse("LANG: en\nORIGINAL: NONE\nTRANSLATION: 无", target: "zh-CN", hint: nil, seconds: 0) == nil)
        #expect(CloudHearing.parse("LANG: en\nORIGINAL: ...\nTRANSLATION: …", target: "zh-CN", hint: nil, seconds: 0) == nil)
        let same = CloudHearing.parse("LANG: zh\nORIGINAL: 好的\nTRANSLATION: OK", target: "zh-CN", hint: "en", seconds: 0)
        #expect(same?.lang == "zh-CN" && same?.translation == "好的")
        #expect(CloudHearing.parse("LANG: en\nORIGINAL: Hi\nTRANSLATION: Hi again", target: "zh-CN", hint: nil, seconds: 0)?.translation == nil)
        #expect(CloudHearing.parse("lang: ja-JP\noriginal: はい\ntranslation: 是", target: "zh-CN", hint: nil, seconds: 0)?.lang == "ja")
    }

    @Test func originalAudioDoesNotRequestOrKeepATranslation() {
        #expect(!CloudHearing.instruction(target: nil).contains("TRANSLATION"))
        let heard = CloudHearing.parse("LANG: en\nORIGINAL: Ready to start.\nTRANSLATION: 准备开始。", target: nil, hint: nil, seconds: 0)
        #expect(heard == CloudHeard(lang: "en", original: "Ready to start.", translation: nil))
    }

    @Test func saysWhyHearingStopped() {
        let erring = CloudHearing.trouble(LingClient.Failure.http(502), service: "ZenMux")
        let away = CloudHearing.trouble(LingClient.Failure.network, service: "ZenMux")
        #expect(erring.contains("ZenMux") && erring.contains("HTTP 502"))
        #expect(away.contains("ZenMux") && !away.contains("HTTP"))
        #expect(CloudHearing.trouble(LingClient.Failure.http(429), service: "ZenMux") == away)
        #expect(CloudHearing.trouble(LingClient.Failure.timeout, service: "ZenMux") == away)
        #expect(CloudHearing.trouble(LingClient.Failure.invalidKey, service: "ZenMux") == L("key 已失效，到设置 › AI 服务里重填"))
    }

    @Test func dropsNoise() {
        for o in ["嗯。", "Mm.", "uh, um", "呃呃呃呃呃", "嗯，嗯，嗯，嗯，嗯，嗯，嗯，嗯，嗯，嗯，嗯，嗯。", String(repeating: "滴答", count: 50),
                  "hmmmm", "うーん", "음…", "喂？", "No no no no no no",
                  "（无语音内容）", "[Music]", "♪♪", "这段音频是一段旋律，没有说话声。", "There is no speech in this audio."] {
            #expect(CloudHearing.isNoise(o), "\(o)")
        }
        for o in ["嗯，好的。", "OK.", "Oh no, it crashed.", "对", "对对对", "谢谢谢谢", "喂喂，能听到吗？", "No, no, no.",
                  "えーと、来週の件ですが", "あの人です", "Okay, let's move on to the quarterly numbers.", "（笑）好的"] {
            #expect(!CloudHearing.isNoise(o), "\(o)")
        }
        let spoken = "我们今天讨论一下这个季度的数字和下个季度的计划安排"
        #expect(CloudHearing.isNoise(spoken, seconds: 1))
        #expect(!CloudHearing.isNoise(spoken, seconds: 4))
        #expect([0, 8, 30].map { CloudHearing.tokens(seconds: $0) } == [800, 380, 800])
    }

    @MainActor @Test func keywordListsRecheckOnlyTheFinalAudioAndKeepItsTiming() async throws {
        let meeting = MeetingSpeechContext(topic: "Design", keywords: ["GPT", "FDE", "AI"])
        let text = "读懂、FDE、AI、GPT、WorkBuild"
        var calls = 0
        var piece = Recognition.Piece(text: text, isFinal: false, start: 12, end: 18, confidence: nil, samples: [1, 2, 3])
        func check() async -> Recognition.Piece {
            await meeting.rechecked(piece, recent: []) {
                calls += 1
                #expect(piece.samples == [1, 2, 3])
                return CloudHeard(lang: "zh-CN", original: "这笔费用怎么收", translation: nil)
            }
        }
        let draft = await check()
        #expect(draft.text == text && calls == 0)
        piece.isFinal = true
        let final = await check()
        #expect(final.text == "这笔费用怎么收" && calls == 1)
        #expect(final.start == 12 && final.end == 18 && final.samples == piece.samples)
        let failed = await meeting.rechecked(piece, recent: []) { nil }
        #expect(failed.text == text)
        let confirmed = await meeting.rechecked(piece, recent: []) { .init(lang: "zh-CN", original: text, translation: nil) }
        #expect(confirmed.text == text)
        #expect(!meeting.needsAnotherListen("今天我们讨论 AI 在医院里怎么用。", recent: [text]))
        #expect(meeting.needsAnotherListen("预算、进度、合同", recent: ["预算、进度、合同"]))
        let repeated = String(repeating: "FDE、AI、GPT、", count: 6)
        #expect(CloudHearing.transcript(repeated, reported: "zh", hint: nil, target: nil, seconds: 4) == nil)
        #expect(CloudHearing.transcript(repeated, reported: "zh", hint: nil, target: nil, seconds: 4, meeting: meeting)?.original == repeated)
    }

    @Test func wavHeader() {
        let wav = CloudHearing.wav([1, 2, 3])
        #expect(wav.count == 50 && wav.prefix(4) == Data("RIFF".utf8))
        #expect(LingClient.pcm(fromWAV: wav).count == 6)
    }

    private func tone(_ seconds: Double, _ amp: Double = 0.3, syllables: Bool = true) -> [Int16] {
        (0..<Int(seconds * 16000)).map { i in
            let env = syllables ? 0.55 + 0.45 * sin(2 * .pi * 4 * Double(i) / 16000) : 1
            return Int16(sin(2 * .pi * 300 * Double(i) / 16000) * env * amp * 32767)
        }
    }

    private func silence(_ seconds: Double) -> [Int16] { Array(repeating: 0, count: Int(seconds * 16000)) }

    private func cut(_ parts: [Int16]...) -> [CloudSegmenter.Piece] {
        var got: [CloudSegmenter.Piece] = []
        var seg = CloudSegmenter()
        for p in parts {
            var i = 0
            while i < p.count {
                seg.feed(Array(p[i..<min(p.count, i + 1600)])) { got.append($0) }
                i += 1600
            }
        }
        seg.flush { got.append($0) }
        return got
    }

    @MainActor @Test func liveConnectionFailureKeepsTurnsIncludingTheLastUnfinishedPhrase() async throws {
        var fallbackStates: [Bool] = []
        var durations: [Double] = []
        let stream = LiveTranscriptionStream(connect: { throw LingClient.Failure.network }, fallback: { wav, seconds in
            durations.append(seconds)
            #expect(LingClient.pcm(fromWAV: wav).count == Int((seconds * 16000).rounded()) * 2)
            return CloudHeard(lang: "en", original: "turn \(durations.count)", translation: nil)
        }, fallbackChanged: { fallbackStates.append($0) })
        for samples in [silence(2), tone(0.5), silence(1), tone(0.55)] {
            let n = AVAudioFrameCount(samples.count)
            let buffer = try #require(AVAudioPCMBuffer(pcmFormat: stream.format, frameCapacity: n))
            buffer.frameLength = n
            samples.withUnsafeBufferPointer { buffer.int16ChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
            stream.append(buffer)
        }
        await stream.finish()
        var pieces: [Recognition.Piece] = []
        for try await piece in stream.results { pieces.append(piece) }
        #expect(fallbackStates == [true])
        #expect(pieces.map(\.text) == ["turn 1", "turn 2"])
        #expect(pieces.allSatisfy { $0.isFinal })
        #expect(durations.count == 2)
        #expect(pieces.first?.start == 1.9)
        #expect(pieces.last?.start == 3.4)
        #expect(pieces.last?.end == 4.05)
    }

    @MainActor @Test func meetingRealtimeKeepsTheLeadInAndWaitsForAPauseInLongSpeech() async throws {
        let stream = LiveTranscriptionStream(meeting: .init(topic: "", keywords: []), connect: { throw LingClient.Failure.network },
                                             fallback: { _, _ in nil }, fallbackChanged: { _ in })
        for samples in [silence(1), tone(4), silence(0.7), tone(4.3), silence(1.4), tone(17.2), silence(1.3)] {
            let n = AVAudioFrameCount(samples.count)
            let buffer = try #require(AVAudioPCMBuffer(pcmFormat: stream.format, frameCapacity: n))
            buffer.frameLength = n
            samples.withUnsafeBufferPointer { buffer.int16ChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
            stream.append(buffer)
        }
        await stream.finish()
        var pieces: [Recognition.Piece] = []
        for try await piece in stream.results where piece.isFinal { pieces.append(piece) }
        try #require(pieces.count == 3)
        #expect(pieces.allSatisfy { $0.samples?.count == Int((($0.end - $0.start) * 16000).rounded()) })
        #expect(abs(pieces[0].start - 0.7) < 0.001)
        #expect(abs(pieces[0].end - 11.2) < 0.001)
        #expect(abs(pieces[1].start - pieces[0].end) < 0.001)
        #expect(abs(pieces[1].end - pieces[1].start - 16) < 0.001)
        #expect(abs(pieces[2].start - pieces[1].end) < 0.001)
    }

    @Test func nextDraftFollowsTheCommittedCaption() {
        #expect(TranscriptPartial.text("今天开会。 好，下一项", after: "今天开会。") == "好，下一项")
        #expect(TranscriptPartial.text("今天开会。", after: "今天开会。").isEmpty)
        #expect(TranscriptPartial.text("正在确认", after: nil) == "正在确认")
    }

    @Test func segmentsOnPauses() {
        let got = cut(silence(0.5), tone(2.0), silence(1.0), tone(1.5), silence(1.0))
        #expect(got.count == 2)
        #expect(abs(got[0].start - 0.35) < 0.05 && abs(got[1].start - 3.35) < 0.05)
        #expect((2.1...2.4).contains(got[0].seconds))
    }

    @Test func meetingFileTranscriptionKeepsAShortPauseInsideTheSameTurn() {
        var segmenter = CloudSegmenter(meeting: true)
        var pieces: [CloudSegmenter.Piece] = []
        for samples in [tone(4), silence(0.7), tone(5), silence(1.4), tone(1)] {
            segmenter.feed(samples) { pieces.append($0) }
        }
        segmenter.flush { pieces.append($0) }
        #expect(pieces.count == 2)
        #expect((9.7...10).contains(pieces.first?.seconds ?? 0))
        #expect((10.8...11.2).contains(pieces.last?.start ?? 0))
    }

    @Test func quietRoomSpeechUsesTheMicrophoneGate() {
        let speech = tone(2, 0.011)
        let quiet = silence(1)
        #expect(cut(speech, quiet).isEmpty)
        var segmenter = CloudSegmenter()
        var pieces: [CloudSegmenter.Piece] = []
        let threshold: Float = 0.0028
        for samples in [tone(1, 0.0009), speech, quiet, tone(2, 0.01, syllables: false), quiet] {
            segmenter.feed(samples, speechThreshold: threshold) { pieces.append($0) }
        }
        segmenter.flush { pieces.append($0) }
        #expect(pieces.count == 1)
        #expect((pieces.first?.seconds ?? 0) > 1.5)
    }

    @Test func cutsLongSpeechAtItsQuietestMoment() {
        let got = cut(tone(7.0), tone(0.3, 0.004), tone(4.0), silence(1.0))
        #expect(got.count == 2)
        #expect((6.9...7.4).contains(got[0].seconds))
        #expect(got.allSatisfy { $0.seconds <= 8 })
        #expect(abs(got[1].start - (got[0].start + got[0].seconds)) < 0.001)
    }

    @Test func ignoresClicksAndHum() {
        #expect(cut(silence(1.0), tone(0.1), silence(1.0)).isEmpty)
        #expect(cut(tone(3.0, 0.002)).isEmpty)
        #expect(cut(tone(3.0, 0.02, syllables: false), silence(1.0)).isEmpty)
        #expect(cut(tone(3.0), silence(1.0)).count == 1)
    }

    @Test func aTranscriptKeepsItsLanguageAndLeavesTranslationToText() {
        let zh = CloudHearing.transcript("这个 feature 我们下个 sprint 再做。", reported: nil, hint: "en", target: "en", seconds: 3)
        #expect(zh?.lang == "zh-CN" && zh?.translation == nil)
        let en = CloudHearing.transcript("We ship on Friday.", reported: nil, hint: "zh-CN", target: "zh-CN", seconds: 2)
        #expect(en?.lang == "en" && en?.translation == nil)
        #expect(CloudHearing.transcript("会議は金曜日です。", reported: nil, hint: nil, target: "zh-CN", seconds: 2)?.lang == "ja")
        #expect(CloudHearing.transcript("회의는 금요일입니다.", reported: nil, hint: nil, target: "zh-CN", seconds: 2)?.lang == "ko")
        #expect(CloudHearing.transcript("Hola a todos.", reported: "spanish", hint: nil, target: "zh-CN", seconds: 2)?.lang == "es")
        #expect(CloudHearing.transcript("Bonjour.", reported: "fr", hint: nil, target: "zh-CN", seconds: 2)?.lang == "fr")
        let same = CloudHearing.transcript("周五发布。", reported: "zh", hint: nil, target: "zh-CN", seconds: 2)
        #expect(same?.translation == "周五发布。")
        #expect(CloudHearing.transcript("  ", reported: nil, hint: nil, target: "en", seconds: 1) == nil)
        #expect(CloudHearing.transcript("嗯。", reported: nil, hint: nil, target: "en", seconds: 1) == nil)
    }
}
