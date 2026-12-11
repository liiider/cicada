import Foundation
import Testing
@testable import Cicada

@MainActor @Suite struct SessionStoreTests {
    @Test func timeOnlyMinutesKeepTheirLinksAcrossLoadAndSave() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appendingPathComponent("legacy")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let raw = """
        {"id":"legacy","title":"Planning","startedAt":"2026-01-01T00:00:00Z","endedAt":"2026-01-01T00:01:00Z","hasAudio":false,
         "lines":[{"id":"a","t":41.6,"src":"Previous remark","speaker":"them","srcLang":"en","dstLang":"en"},
                  {"id":"b","t":42,"src":"Friday works","speaker":"them","srcLang":"en","dstLang":"en"}],
         "notes":{"summary":"Planning","topics":[{"start":40,"title":"Schedule","summary":"Dates","points":["Friday"],"pointTimes":[42],
                  "fishbone":{"question":"Why?","branches":[{"label":"Timing","detail":"Friday","t":42,"support":2}]}}],
                  "conclusions":[{"text":"Friday works","support":2,"t":42}],"todos":[{"text":"Confirm Friday","support":0,"t":42}],
                  "terms":[],"covered":2,"final":true}}
        """
        try Data(raw.utf8).write(to: folder.appendingPathComponent("session.json"))
        let store = SessionStore(root: root)
        let expected = try #require(JSONDecoder().decode(LegacyNotesEnvelope.self, from: Data(raw.utf8)).notes)
        #expect(store.session("legacy")?.notes == expected)
        store.rename("legacy", to: "Planning review")
        let saved = try #require(SessionStore(root: root).session("legacy"))
        #expect(saved.notes == expected)
        let time = try #require(saved.notes?.conclusions.first?.t)
        #expect(TranscriptLine.at(time, in: saved.lines)?.id == "b")
    }

    private struct LegacyNotesEnvelope: Decodable { let notes: MeetingNotes? }

    func store() -> SessionStore {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("cicada-store-\(UUID().uuidString)")
        return SessionStore(root: root)
    }

    func record(_ store: SessionStore, _ id: String) {
        FileManager.default.createFile(atPath: AudioFileWriter.partial(store.systemAudioURL(id)).path, contents: Data(count: 1024))
    }

    @Test func aMeetingWithNothingSaidIsDropped() {
        let s = store()
        let id = s.begin().id
        record(s, id)
        s.end()
        #expect(s.session(id) == nil)
        #expect(!FileManager.default.fileExists(atPath: s.folder(id).path))
    }

    @Test func aRecordingWithSpeechIsKeptWithoutLines() {
        let s = store()
        let id = s.begin().id
        record(s, id)
        s.end(heardSpeech: true)
        #expect(s.session(id)?.hasAudio == true)
        #expect(FileManager.default.fileExists(atPath: AudioFileWriter.partial(s.systemAudioURL(id)).path))
    }

    @Test func speechWithoutARecordingLeavesNothingToKeep() {
        let s = store()
        let id = s.begin().id
        s.end(heardSpeech: true)
        #expect(s.session(id) == nil)
    }
}
