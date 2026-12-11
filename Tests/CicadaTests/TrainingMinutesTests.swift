import Foundation
import Testing
@testable import Cicada

@MainActor
struct TrainingMinutesTests {
    private let response = #"{"title":"课程","summary":"总结","study":"学习资料","participants":"学员发言"}"#

    private func line(_ text: String, _ t: Double) -> TranscriptLine {
        TranscriptLine(id: "l\(t)", t: t, speaker: "them", src: text, srcLang: "zh-CN", dstLang: "en")
    }

    @Test func preparesAndPinsRoleTranscriptBeforeWritingEitherDocument() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let audio = root.appendingPathComponent("clip.wav")
        try CloudHearing.wav(Array(repeating: Int16(100), count: 32_000)).write(to: audio)
        let s = store.beginImport(file: audio, recordedAt: Date(), duration: 2)
        store.append(line("这是一条现场发言", 0), to: s.id)
        store.finishImport(s.id)
        let session = try #require(store.session(s.id))
        let brief = AdvisorBrief(kind: .training)
        var reads = 0, roles = 0, finals = 0
        let engine = TrainingMinutes(store: store, ask: { text, _, final in
            if final {
                finals += 1
                #expect(text.contains("00:00 讲师：准备后的输入"))
                #expect(!text.contains("这是一条现场发言"))
                return response
            }
            roles += 1
            #expect(text.contains("声音复听结果"))
            #expect(text.contains("这是一条现场发言"))
            return "00:00 讲师：准备后的输入"
        }, hear: { method, samples, _ in
            #expect(method == .apple)
            #expect(samples.count == 32_000)
            reads += 1
            return "声音复听结果"
        })
        let first = try await engine.write([(session, brief)], review: .full, hearing: .apple, language: "Chinese")
        let second = try await engine.write([(session, brief)], review: .full, hearing: .apple, language: "Chinese")
        #expect(first == second)
        #expect(first.study == "学习资料" && first.participants == "学员发言")
        #expect(reads == 1 && roles == 1 && finals == 2)
        #expect(store.session(s.id)?.lines == session.lines)
    }

    @Test func flagsOnlySuspectWindowsAndMergesOverlaps() {
        let session = Session(id: "s", title: "培训", startedAt: Date(), lines: [
            line("同一术语在不同部门可能有不同口径。", 0),
            line("AI、FDE、WorkBuddy、AI、FDE、WorkBuddy", 40),
            line("AI、FDE、WorkBuddy、AI、FDE、WorkBuddy", 46),
            line("请业务员拿一份报价单给我们看。", 58)
        ], hasAudio: true)
        let ranges = TrainingMinutes.suspects(session, context: .init(topic: "", keywords: []))
        #expect(ranges == [38..<60])
    }

    @Test func manuallySelectedSessionsAreOrderedAndUnselectedSessionsStayOut() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        var chosen: [Session] = []
        for i in 1...3 {
            let s = store.beginImport(file: root.appendingPathComponent("missing-\(i)"), recordedAt: Date(timeIntervalSince1970: Double(i)), duration: 5)
            store.append(line("sample-\(i)", 0), to: s.id)
            store.finishImport(s.id)
            if i != 2 { chosen.append(try #require(store.session(s.id))) }
        }
        let engine = TrainingMinutes(store: store, ask: { text, _, final in
            #expect(!text.contains("sample-2"))
            if final {
                let first = try #require(text.range(of: "sample-1"))
                let last = try #require(text.range(of: "sample-3"))
                #expect(first.lowerBound < last.lowerBound)
                return response
            }
            return text.contains("sample-1") ? "sample-1" : "sample-3"
        }, hear: { _, _, _ in Issue.record("audio called in transcript mode"); return "" })
        let docs = try await engine.write(chosen.reversed().map { ($0, AdvisorBrief(kind: .training)) },
                                          review: .transcript, hearing: .openai, language: "Chinese", exportInput: root)
        #expect(docs.inputSignature == nil)
        try docs.write(to: root)
        #expect(try String(contentsOf: root.appendingPathComponent(L("培训学习资料") + ".md"), encoding: .utf8) == docs.study)
        #expect(try String(contentsOf: root.appendingPathComponent(L("负责人要求与学员发言") + ".md"), encoding: .utf8) == docs.participants)
        #expect(try String(contentsOf: root.appendingPathComponent(L("会后逐字稿") + ".md"), encoding: .utf8).contains("sample-1"))
    }
}
