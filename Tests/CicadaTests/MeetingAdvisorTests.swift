import AppKit
import CryptoKit
import Foundation
import Testing
@testable import Cicada

@MainActor @Suite struct MeetingAdvisorTests {
    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func line(_ n: Int, _ text: String) -> TranscriptLine {
        TranscriptLine(id: "l\(n)", t: Double(n), speaker: "them", src: text, srcLang: "zh", dstLang: "en")
    }

    private func reply(_ analysis: String, _ action: String, _ ids: [String]) throws -> String {
        let items = ids.isEmpty ? [] : [AdvisorItem(analysis: analysis, action: action, evidence: ids)]
        return String(decoding: try JSONEncoder().encode(AdvisorReport(memory: "周会目标", items: items)), as: UTF8.self)
    }

    @Test func meetingSpeakerNumbersSurviveLateIdentificationEditsAndReopening() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let id = store.begin().id
        let advisor = MeetingAdvisor(store: store) { _, _ in throw LingClient.Failure.network }
        advisor.begin(AdvisorBrief(people: "林老师"), id: id)
        store.append(line(1, "你好"))
        var first = line(2, "嗯")
        first.voice = 9
        store.append(first)
        #expect(SpeakerLabels.numbers(try #require(store.session(id))) == ["l2": 1])
        store.setVoice(lineID: "l1", 3)
        store.append(line(3, "继续"))
        store.append(line(4, "好"))
        store.append(line(5, "收到"))
        store.setLineVoices(id, lines: ["l5"], 9)
        store.setVoiceGuesses(id, [9: VoiceGuess(name: "林老师", evidence: "l2")])
        let numbered = try #require(store.session(id))
        #expect(SpeakerLabels.names(numbered).isEmpty)
        #expect(AdvisorLine.transcript(numbered).map(\.speaker) == ["speaker #2", "speaker #1", "unknown", "unknown", "speaker #1"])
        let numbers = SpeakerLabels.numbers(numbered)
        #expect(TranscriptParagraphs.group(numbered.lines, numbers, separateUnidentified: true).count == 5)
        #expect(SpeakerLabels.numbers(numbered.lines).isEmpty)
        let snapshot = try #require(store.voiceSnapshot(id))
        store.mergeVoice(id, 9, into: 3)
        #expect(SpeakerLabels.voiceNumbers(try #require(store.session(id))) == [3: 2])
        store.restore(id, snapshot)
        store.setVoiceName(id, voice: 9, "林老师")
        store.end()
        let reopened = try #require(SessionStore(root: root).session(id))
        #expect(SpeakerLabels.numbers(reopened) == numbers)
        #expect(SpeakerLabels.names(reopened) == [1: "林老师"])
        #expect(AdvisorLine.transcript(reopened)[1].speaker == "林老师")
        let prompt = NotesEngine.prompt(notes: MeetingNotes(), lines: [first], from: 0, language: "Chinese", final: true,
                                        names: SpeakerLabels.names(reopened), numbers: numbers)
        #expect(prompt.contains("[L1 00:02 林老师]"))
    }

    @Test func oldMeetingKeepsExistingNumbersAndFinishedStrategyWhenQuietVoicesBecomeVisible() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let id = store.begin().id
        for (index, voice) in [8, 4, 4, 4, 4, 4, 7, 7, 7, 7, 7].enumerated() {
            var l = line(index, "需要核实进展")
            l.voice = voice
            store.append(l)
        }
        store.end()
        let old = try #require(store.session(id))
        #expect(SpeakerLabels.voiceNumbers(old) == [4: 1, 7: 2])
        var record = AdvisorRecord(brief: AdvisorBrief())
        record.final = true
        record.report = AdvisorReport(memory: "已有策略")
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        record.transcriptDigest = Data(SHA256.hash(data: try encoder.encode(AdvisorLine.transcript(old))))
        let dir = store.folder(id).appendingPathComponent("private")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try encoder.encode(record).write(to: dir.appendingPathComponent("assistant.json"))
        let advisor = MeetingAdvisor(store: store) { _, _ in
            Issue.record("Reopening a final strategy should not call the API")
            throw LingClient.Failure.network
        }
        advisor.resume()
        #expect(advisor.records[id]?.final == true && advisor.records[id]?.report == record.report)
        #expect(SpeakerLabels.voiceNumbers(try #require(SessionStore(root: root).session(id))) == [4: 1, 7: 2, 8: 3])
    }

    @Test(arguments: [true, false])
    func weeklyMeetingRetiresOrKeepsQuestionsAndKeepsStrategyPrivate(decided: Bool) async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let id = store.begin().id
        let material = AdvisorMaterial(filename: "PRIVATE-agenda.md", text: "# PRIVATE-AGENDA\n- 核对上线条件")
        let brief = AdvisorBrief(kind: .weekly, topic: " 上线安排 ", background: material.appending(to: "确认上线条件"), people: "PRIVATE-BRIEF")
        var calls = 0
        let advisor = MeetingAdvisor(store: store) { prompt, final in
            calls += 1
            #expect(prompt.contains(brief.people))
            #expect(prompt.contains("PRIVATE-AGENDA"))
            if final {
                #expect(!prompt.contains("开发完成，测试尚未结束"))
                #expect(prompt.contains("下午两点给环境") && prompt.contains(decided ? "周五先不上" : "先放一下"))
                return try reply("PRIVATE-STRATEGY", decided ? "周四核对回归结果" : "请主持人确认时间", ["l5"])
            }
            if calls == 1 {
                #expect(!prompt.contains("回归至少两天"))
                return try reply("", "", [])
            }
            if prompt.contains("周五先不上") { return try reply("", "", []) }
            return try reply("开发完成，测试尚未结束", "谁来决定周五能否上线？", ["l2", "l3"])
        }
        advisor.begin(brief, id: id)
        #expect(store.session(id)?.displayTitle == "上线安排")
        #expect(advisor.records[id]?.brief.topic == "上线安排")
        store.append(line(1, "今天确认周五能否上线"))
        store.append(line(2, "开发做完了，我觉得周五能上"))
        _ = try await advisor.update(id)
        #expect(advisor.records[id]?.report.items.isEmpty == true)
        store.append(line(3, "环境还没给，回归至少两天"))
        _ = try await advisor.update(id)
        #expect(advisor.records[id]?.report.items.first?.evidence == ["l2", "l3"])
        store.append(line(4, "下午两点给环境，我协调"))
        store.append(line(5, decided ? "周五先不上，周四再看结果" : "先放一下，下一项"))
        _ = try await advisor.update(id)
        #expect(advisor.records[id]?.report.items.isEmpty == decided)
        store.end()
        _ = try await advisor.update(id)
        let record = try #require(advisor.records[id])
        #expect(record.final)
        let history = try #require(record.history)
        #expect(history.map(\.item.action) == ["谁来决定周五能否上线？"])
        #expect(history.first?.quotes.contains { $0.contains("回归至少两天") } == true)
        let privateFile = record.markdown(for: try #require(store.session(id)))
        #expect(privateFile.contains("谁来决定周五能否上线？") && privateFile.contains("PRIVATE-STRATEGY"))
        #expect(record.report.items.first?.action == (decided ? "周四核对回归结果" : "请主持人确认时间"))
        let loaded = SessionStore(root: root)
        let session = try #require(loaded.session(id))
        let reopened = MeetingAdvisor(store: loaded) { _, _ in throw LingClient.Failure.network }
        #expect(reopened.records[id] == record)
        let share = ShareProjection.encode(ShareProjection.doc(session, scope: .full, names: true))
        let stored = try String(contentsOf: store.folder(id).appendingPathComponent("session.json"), encoding: .utf8)
        for content in [stored, TranscriptExport.markdown(session), TranscriptExport.srt(session), String(decoding: share, as: UTF8.self)] {
            #expect(!content.contains("PRIVATE-"))
        }
    }

    @Test func meetingInputUsesSelectedLanguageAndKeepsAutoAvailable() throws {
        let japanese = try #require(sourceLanguages.first { $0.code == "ja" })
        let chinese = try #require(sourceLanguages.first { $0.code == "zh-CN" })
        var brief = AdvisorBrief()
        #expect(brief.inputMode(source: .auto, myLanguage: "zh-CN") == .fixed(chinese))
        #expect(brief.inputMode(source: .fixed(japanese), myLanguage: "zh-CN") == .fixed(japanese))
        #expect(brief.inputMode(source: .auto, myLanguage: "nl") == .auto)
        brief.spokenLocale = "zh-CN"
        #expect(brief.inputMode(source: .fixed(japanese), myLanguage: "en") == .fixed(chinese))
        #expect(LiveTranscriptionSocket.transcriptionSettings(language: chinese.code)["languages"] as? [String] == ["zh-cn"])
        brief.spokenLocale = "auto"
        #expect(brief.inputMode(source: .fixed(chinese), myLanguage: "zh-CN") == .auto)
        #expect(LiveTranscriptionSocket.transcriptionSettings(language: nil)["languages"] == nil)
    }

    @Test func chineseMinutesRejectHangulAndAllowQuotedKorean() {
        let korean = MeetingNotes(summary: "금요일까지 검토를 마치기로 했습니다.")
        #expect(!NotesEngine.written(korean, in: "Simplified Chinese"))
        #expect(NotesEngine.written(korean, in: "Korean"))
        #expect(NotesEngine.written(MeetingNotes(summary: "团队讨论了“안녕하세요”的含义和使用场景。"), in: "Simplified Chinese"))
    }

    @Test func optionalTopicUsesMeetingTypeAndLocalStartDate() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let session = store.begin()
        let advisor = MeetingAdvisor(store: store) { _, _ in throw LingClient.Failure.network }
        let legacy = Data(#"{"kind":"training","topic":"  ","goal":"","people":""}"#.utf8)
        let brief = try JSONDecoder().decode(AdvisorBrief.self, from: legacy)
        #expect(brief.background.isEmpty)
        let calendar = Calendar(identifier: .gregorian)
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 8)))
        #expect(brief.resolvedTopic(on: date) == "\(AdvisorKind.training.title) 2026-12-08")
        advisor.begin(brief, id: session.id)
        let title = brief.resolvedTopic(on: session.startedAt)
        #expect(store.session(session.id)?.displayTitle == title)
        #expect(advisor.records[session.id]?.brief.topic == title)
    }

    @Test func savedTypesCanBeReusedWhileExistingMeetingsKeepTheirGuidance() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("types.json")
        let types = AdvisorTypes(url: url)
        let builtin = AdvisorType.standard(.interview)
        var draft = builtin.copyForEditing()
        #expect(draft.id != builtin.id && draft.base == .interview && draft.guidance == builtin.guidance)
        draft.name = " 招聘复盘 "
        draft.guidance = "我是面试官，建议一个用于核实候选人个人贡献的追问。"
        let selected = try types.save(draft)
        #expect(selected.name == "招聘复盘")
        #expect(AdvisorTypes(url: url).all.last == selected)
        let store = SessionStore(root: root.appendingPathComponent("sessions"))
        let id = store.begin().id
        let advisor = MeetingAdvisor(store: store) { prompt, _ in
            #expect(prompt.contains(selected.guidance))
            #expect(!prompt.contains("新说明") && !prompt.contains(builtin.guidance))
            return try reply("核实贡献", "你具体负责哪一步？", ["l1"])
        }
        advisor.begin(AdvisorBrief(kind: selected.base, meetingType: selected), id: id)
        draft.guidance = "新说明"
        try types.save(draft)
        #expect(types.all.count == AdvisorKind.allCases.count + 1)
        store.append(line(1, "项目由我们团队完成"))
        _ = try await advisor.update(id)
        store.end()
        _ = try await advisor.update(id)
        #expect(advisor.records[id]?.brief.topic.hasPrefix("招聘复盘 ") == true)
        #expect(advisor.records[id]?.brief.meetingType == selected)
        let restored = MeetingAdvisor(store: store) { _, _ in throw LingClient.Failure.network }
        #expect(restored.records[id]?.brief.meetingType == selected)
        let meeting = try #require(store.session(id))
        #expect(!TranscriptExport.markdown(meeting).contains(selected.guidance))
    }

    @Test func editedBuiltinsCanBeRestoredAndInvalidChangesLeaveTheLibraryIntact() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("types.json")
        let types = AdvisorTypes(url: url)
        let original = AdvisorType.standard(.training)
        var edited = original
        edited.name = "课程评议"
        edited.guidance = "帮助讲师记录听众的问题"
        try types.save(edited)
        #expect(AdvisorTypes(url: url).all.contains(edited))
        let before = types.all
        #expect(throws: AdvisorTypes.SaveError.duplicate) { try types.save(AdvisorType(name: edited.name, guidance: "提炼要点")) }
        #expect(throws: AdvisorTypes.SaveError.missing) { try types.save(AdvisorType(name: "客户访谈", guidance: "  ")) }
        #expect(types.all == before && AdvisorTypes(url: url).all == before)
        try types.save(original)
        #expect(AdvisorTypes(url: url).all == AdvisorKind.allCases.map(AdvisorType.standard))
    }

    @Test func importsMarkdownTextAndRejectsEmptyInvalidOrOversizedFiles() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("议程.md")
        let markdown = "# 本周议程\n\n- 确认负责人\n"
        for data in [Data([0xef, 0xbb, 0xbf]) + Data(markdown.utf8), try #require(markdown.data(using: .utf16))] {
            try data.write(to: url)
            #expect(try await AdvisorMaterial.read(url) == AdvisorMaterial(filename: "议程.md", text: markdown))
        }
        for (data, error) in [(Data(" \r\n ".utf8), AdvisorMaterial.ImportError.empty),
                              (Data([0xff, 0x00]), .unreadable), (Data(repeating: 97, count: 65_537), .tooLarge)] {
            try data.write(to: url)
            await #expect(throws: error) { try await AdvisorMaterial.read(url) }
        }
    }

    @Test func typedAndImportedMaterialsSurviveReopeningAndLegacyBriefs() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let job = root.appendingPathComponent("JD.md")
        let resume = root.appendingPathComponent("CV.docx")
        try Data("岗位要求".utf8).write(to: job)
        let doc = NSAttributedString(string: "我的项目")
        try doc.data(from: NSRange(location: 0, length: doc.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.officeOpenXML]).write(to: resume)
        let text = try await AdvisorMaterial.importing([job, resume], into: "我想突出个人贡献")
        #expect(text.contains("我想突出个人贡献\n\n## JD.md\n岗位要求\n\n## CV.docx\n我的项目"))
        let brief = AdvisorBrief(kind: .interview, background: text)
        #expect(try JSONDecoder().decode(AdvisorBrief.self, from: JSONEncoder().encode(brief)) == brief)
        let legacy = Data(#"{"kind":"training","topic":"","people":"","goal":"原目标","material":{"filename":"旧讲义.md","text":"旧资料"}}"#.utf8)
        #expect(try JSONDecoder().decode(AdvisorBrief.self, from: legacy).background == "原目标\n\n## 旧讲义.md\n旧资料")
        await #expect(throws: AdvisorMaterial.ImportError.tooLarge) {
            try await AdvisorMaterial.importing([job], into: String(repeating: "a", count: AdvisorMaterial.textLimit))
        }
    }

    @Test func importsPDFTextAndRejectsABlankPage() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("JD.pdf")
        var page = CGRect(x: 0, y: 0, width: 300, height: 200)
        for hasText in [true, false] {
            let context = try #require(CGContext(url as CFURL, mediaBox: &page, nil))
            context.beginPDFPage(nil)
            if hasText {
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
                ("Job description" as NSString).draw(at: CGPoint(x: 20, y: 100), withAttributes: [.font: NSFont.systemFont(ofSize: 15)])
                NSGraphicsContext.restoreGraphicsState()
            }
            context.endPDFPage()
            context.closePDF()
            if hasText { #expect(try await AdvisorMaterial.read(url).text.contains("Job description")) }
            else { await #expect(throws: AdvisorMaterial.ImportError.empty) { try await AdvisorMaterial.read(url) } }
        }
    }

    @Test func repeatedAdviceWaitsForARealChangeBeforeReturning() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let id = store.begin().id
        var state = AdvisorReport.LiveState.show
        var item = AdvisorItem(analysis: "范围未定", action: "确认交付范围", evidence: ["l1"], trigger: "l1")
        let advisor = MeetingAdvisor(store: store) { _, _ in
            String(decoding: try JSONEncoder().encode(AdvisorReport(items: [item], liveState: state)), as: UTF8.self)
        }
        advisor.begin(AdvisorBrief(), id: id)
        store.append(line(1, "先做一点出来"))
        _ = try await advisor.update(id)
        store.append(line(2, "嗯"))
        item = AdvisorItem(analysis: "范围仍待定", action: "要交付哪些内容？", evidence: ["l1", "l2"], trigger: "l1")
        _ = try await advisor.update(id)
        #expect(advisor.records[id]?.history?.count == 1)
        #expect(advisor.records[id]?.report.items.first?.action == "确认交付范围")
        state = .waiting
        store.append(line(3, "我刚问过范围了，等回复"))
        _ = try await advisor.update(id)
        #expect(advisor.records[id]?.report.items.isEmpty == true)
        state = .show
        store.append(line(4, "还在等"))
        _ = try await advisor.update(id)
        #expect(advisor.records[id]?.report.items.isEmpty == true)
        store.append(line(5, "新增三种格式，今天必须确定排期"))
        item = AdvisorItem(analysis: "范围已扩大", action: "确认新增格式的排期", evidence: ["l1", "l5"], trigger: "l5")
        _ = try await advisor.update(id)
        #expect(advisor.records[id]?.history?.count == 2)
        #expect(advisor.records[id]?.report.items == [item])
    }

    @Test func correctionsDuringAnalysisDiscardStaleResultAndLongMeetingsAdvanceInOrder() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let id = store.begin().id
        for n in 1...43 { store.append(line(n, "utterance-\(n)!")) }
        var calls = 0
        let advisor = MeetingAdvisor(store: store) { prompt, _ in
            calls += 1
            if calls == 1 {
                #expect(!prompt.contains("utterance-43!"))
                store.setSource(lineID: "l1", "corrected")
                return try reply("outdated", "old", ["l1"])
            }
            if calls == 2 {
                #expect(prompt.contains("corrected"))
                return try reply("first group", "follow up", ["l1"])
            }
            #expect(prompt.contains("utterance-43!") && prompt.contains("corrected"))
            return try reply("current", "ask", ["l1", "l43"])
        }
        advisor.begin(AdvisorBrief(), id: id)
        #expect(try await advisor.update(id))
        #expect(advisor.records[id]?.report.items.isEmpty == true)
        #expect(try await advisor.update(id))
        #expect(try await !advisor.update(id))
        #expect(advisor.records[id]?.report.items.first?.evidence == ["l1", "l43"])
    }

    @Test func automaticallyCompletesPendingMeetingAfterRelaunch() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let id = store.begin().id
        let first = MeetingAdvisor(store: store) { _, _ in throw LingClient.Failure.network }
        first.begin(AdvisorBrief(kind: .interview), id: id)
        store.append(line(1, "举个具体例子"))
        store.end()
        await #expect(throws: LingClient.Failure.network) { try await first.update(id) }
        let reopened = SessionStore(root: root)
        let retry = MeetingAdvisor(store: reopened) { _, final in
            #expect(final)
            return try reply("example", "follow up", ["l1"])
        }
        retry.resume()
        for _ in 0..<50 where retry.records[id]?.final != true { try await Task.sleep(for: .milliseconds(20)) }
        #expect(retry.records[id]?.final == true)
        let ordinary = store.begin().id
        #expect(ordinary != id)
        #expect(first.records[ordinary] == nil)
    }

    @Test func deletingAMeetingDuringAnalysisDoesNotRestoreItsFiles() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let id = store.begin().id
        let advisor = MeetingAdvisor(store: store) { _, _ in
            store.delete(id)
            return try reply("old meeting", "ask", ["l1"])
        }
        advisor.begin(AdvisorBrief(), id: id)
        store.append(line(1, "测试"))
        store.end()
        #expect(try await !advisor.update(id))
        #expect(!FileManager.default.fileExists(atPath: store.folder(id).path))
    }

    @Test func emptyRecoveredAudioStopsRequestingAdvice() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let session = store.begin()
        let advisor = MeetingAdvisor(store: store) { _, _ in throw LingClient.Failure.network }
        advisor.begin(AdvisorBrief(), id: session.id)
        try Data().write(to: store.systemAudioURL(session.id))
        store.end(heardSpeech: true)
        let recovered = try #require(store.session(session.id))
        #expect(recovered.fromRecording)
        advisor.transcribed(recovered)
        #expect(advisor.records[session.id]?.final == true)
        #expect(advisor.records[session.id]?.report.items.isEmpty == true)
    }

    @Test func unknownEvidenceIsRejected() throws {
        let raw = try reply("claim", "ask", ["missing"])
        #expect(throws: LingClient.Failure.parse) { try MeetingAdvisor.parse(raw, allowed: ["l1"]) }
    }

    @Test func aLateCloudResultDoesNotEraseTheNextDraftOrReviveTheLastOne() {
        var draft = MeetingPreview()
        let earlier = Recognition.Piece(text: "周五上线", isFinal: false, start: 0, end: 2, confidence: nil)
        draft.heard(earlier, offset: 0)
        #expect(draft.text == "周五上线")
        let next = Recognition.Piece(text: "还要看测试结果", isFinal: false, start: 3, end: 5, confidence: nil)
        draft.heard(next, offset: 0)
        draft.finalized(through: 3)
        #expect(draft.text == "还要看测试结果")
        let stale = Recognition.Piece(text: "周五上线", isFinal: true, start: 0, end: 3.2, confidence: nil)
        draft.heard(stale, offset: 0)
        #expect(draft.text == "还要看测试结果")
        draft.finalized(through: 6)
        draft.heard(earlier, offset: 0)
        #expect(draft.text.isEmpty)
    }

    @Test func livePassGroupsFinalLinesAndCanStaySilentUntilTheMeetingEnds() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root)
        let id = store.begin().id
        var passes: [Bool] = []
        let advisor = MeetingAdvisor(store: store) { prompt, final in
            passes.append(final)
            #expect(prompt.contains("早上好") && prompt.contains("我们开始吧"))
            return try reply("", "", [])
        }
        advisor.begin(AdvisorBrief(people: "李明"), id: id)
        store.onSave = { advisor.changed($0) }
        store.append(line(1, "早上好"))
        store.saveNow(id)
        try await Task.sleep(for: .milliseconds(50))
        #expect(passes.isEmpty)
        store.append(line(2, "能听到"))
        store.append(line(3, "我们开始吧"))
        let session = try #require(store.session(id))
        #expect(AdvisorLine.transcript(session).allSatisfy { $0.speaker == "unknown" })
        for _ in 0..<40 where passes.isEmpty { try await Task.sleep(for: .milliseconds(50)) }
        #expect(passes == [false])
        #expect(advisor.records[id]?.history?.isEmpty == true)
        store.append(line(4, "再见"))
        store.saveNow(id)
        store.end()
        for _ in 0..<40 where advisor.records[id]?.final != true { try await Task.sleep(for: .milliseconds(50)) }
        #expect(passes == [false, true])
    }

    @Test func aVerboseModelStillFitsTheLivePane() throws {
        let items = ["missing", "a", "b", "c"].map { AdvisorItem(analysis: "背景", action: "追问", evidence: [$0]) }
        let raw = String(decoding: try JSONEncoder().encode(AdvisorReport(items: items)), as: UTF8.self)
        let live = try MeetingAdvisor.parse(raw, allowed: ["a", "b", "c"], limit: 2)
        #expect(live.items.flatMap(\.evidence) == ["a", "b"])
    }

    @Test func folderSyncBackfillsPrivateAdviceAndUpdatesItAfterPublicMinutes() async throws {
        final class Prefs: FolderExportPrefs {
            var exportOn = true
            var exportFolder = ""
        }
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SessionStore(root: root.appendingPathComponent("sessions"))
        let id = store.begin().id
        store.append(line(1, "公开发言"))
        store.end()
        let prefs = Prefs()
        let output = root.appendingPathComponent("export")
        prefs.exportFolder = output.path
        let exporter = FolderExporter(store: store, settings: prefs, indexURL: root.appendingPathComponent("index.json"))
        exporter.ended(id)
        exporter.writeAll()
        for _ in 0..<100 where exporter.file(for: id) == nil { try await Task.sleep(for: .milliseconds(30)) }
        let publicFile = try #require(exporter.file(for: id))
        let original = try String(contentsOf: publicFile, encoding: .utf8)
        var advice = "PRIVATE-LIVE"
        exporter.hasAdvice = { $0 == id }
        exporter.adviceMarkdown = { _ in advice }
        let stem = publicFile.deletingPathExtension().lastPathComponent + " · " + L("私人策略")
        let foreign = output.appendingPathComponent(stem + ".md")
        try Data("prior file".utf8).write(to: foreign)
        let companion = output.appendingPathComponent(stem + " 2.md")
        exporter.restoreAdviceExports()
        for _ in 0..<100 where !FileManager.default.fileExists(atPath: companion.path) { try await Task.sleep(for: .milliseconds(30)) }
        #expect(try String(contentsOf: companion, encoding: .utf8) == advice)
        advice = "PRIVATE-FINAL"
        exporter.adviceSaved(id)
        exporter.writeAll()
        for _ in 0..<100 where (try? String(contentsOf: companion, encoding: .utf8)) != advice { try await Task.sleep(for: .milliseconds(30)) }
        #expect(try String(contentsOf: companion, encoding: .utf8) == advice)
        #expect(try String(contentsOf: publicFile, encoding: .utf8) == original)
        #expect(try String(contentsOf: foreign, encoding: .utf8) == "prior file")
        #expect(try FileManager.default.contentsOfDirectory(atPath: output.path).count == 3)
    }
}
