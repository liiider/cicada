import AppKit
import Testing
@testable import Cicada

@Suite struct ExportTests {
    private func line(_ id: String, _ t: Double, _ speaker: String, _ src: String, _ dst: String?) -> TranscriptLine {
        TranscriptLine(id: id, t: t, speaker: speaker, src: src, dst: dst, srcLang: "en", dstLang: "zh-CN")
    }

    private var session: Session {
        Session(id: "s", title: "Weekly", startedAt: Date(timeIntervalSince1970: 0), endedAt: Date(timeIntervalSince1970: 600),
                lines: [line("1", 1.5, "them", "Hello.", "你好。"),
                        line("2", 3.25, "me", "Same", "Same"),
                        line("3", 20, "them", "Bye.", nil)],
                hasAudio: false, notes: nil, renamed: true)
    }

    @Test func clockFormats() {
        #expect(TranscriptExport.clock(0) == "00:00")
        #expect(TranscriptExport.clock(-5) == "00:00")
        #expect(TranscriptExport.clock(125.9) == "02:05")
        #expect(TranscriptExport.clock(3725) == "1:02:05")
    }

    @Test func srtTimesAndTranslations() {
        let srt = TranscriptExport.srt(session)
        let cues = srt.components(separatedBy: "\n\n").filter { !$0.isEmpty }
        #expect(cues.count == 3)
        #expect(cues[0] == "1\n00:00:01,500 --> 00:00:03,250\nHello.\n你好。")
        #expect(cues[1] == "2\n00:00:03,250 --> 00:00:11,250\n[同传] Same")
        #expect(cues[2] == "3\n00:00:20,000 --> 00:00:24,000\nBye.")
    }

    @Test func markdownHasTitleLinesAndQuotes() {
        let md = TranscriptExport.markdown(session)
        #expect(md.hasPrefix("# Weekly\n\n"))
        #expect(md.contains("**[00:01] 对方**  \nHello.\n> 你好。\n"))
        #expect(md.contains("**[00:03] 你 · 同传**  \nSame\n\n"))
        #expect(!md.contains("> Same"))
    }

    @MainActor @Test func transcriptExportsMatchTheSelectedLanguageAndKeepCorrections() throws {
        _ = NSApplication.shared
        var s = session
        s.notes = MeetingNotes()
        s.notes?.summary = "Meeting summary"
        s.lines[0].fixes = [LineFix(from: "Hello", to: "Welcome", user: true)]
        for mode in [TranscriptExport.Language.original, .translated, .bilingual] {
            let data = try TranscriptExport.docx(s, language: mode)
            let word = try NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.officeOpenXML],
                                              documentAttributes: nil).string
            for text in [TranscriptExport.markdown(s, language: mode), TranscriptExport.html(s, language: mode), word] {
                #expect(text.contains("Welcome.") == (mode != .translated))
                #expect(!text.contains("Hello."))
                #expect(text.contains("你好。") == (mode != .original))
                #expect(text.contains("Bye.") == (mode != .translated))
                #expect(text.components(separatedBy: "Same").count == 2)
                #expect(text.contains("Meeting summary"))
            }
        }
    }

    @Test func translationOnlySubtitlesSkipMissingCuesWithoutExtendingTheirNeighbours() {
        var s = session
        s.lines[1].dst = " \n"
        s.lines[2].dst = "Au revoir."
        let srt = TranscriptExport.srt(s, language: .translated)
        #expect(srt == "1\n00:00:01,500 --> 00:00:03,250\n你好。\n\n2\n00:00:20,000 --> 00:00:24,000\nAu revoir.\n\n")
        let original = TranscriptExport.srt(s, language: .original)
        #expect(original.contains("Hello.") && original.contains("Bye.") && !original.contains("你好。"))
    }

    @MainActor @Test func originalOnlyCopyContainsNoTranslationInAnyPasteboardFormat() throws {
        _ = NSApplication.shared
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        RichCopy.session(session, language: .original, into: board)
        let rtfd = try #require(board.data(forType: .rtfd))
        let rich = try #require(NSAttributedString(rtfd: rtfd, documentAttributes: nil))
        for text in [board.string(forType: .string), board.string(forType: .html), rich.string] {
            let text = try #require(text)
            #expect(text.contains("Hello.") && !text.contains("你好。"))
        }
    }
}

@Suite struct RichCopyTests {
    private var notes: MeetingNotes {
        var n = MeetingNotes()
        n.summary = "A <b> & \"c\""
        n.topics = [NoteTopic(start: 65, title: "Why late", summary: "", points: ["one"],
                              fishbone: Fishbone(question: "Why?", branches: [FishboneBranch(label: "Tests", detail: "not run", t: 70, support: 2)]))]
        n.todos = [NoteItem(text: "Ship", owner: nil, support: 1)]
        return n
    }

    @Test func escapesAndKeepsStructure() {
        let html = TranscriptExport.notesHTML(notes)
        #expect(html.contains("<p>A &lt;b&gt; &amp; &quot;c&quot;</p>"))
        #expect(html.contains("<h3>01:05 Why late</h3>"))
        #expect(html.contains("<li>one</li>"))
        #expect(html.contains("<li>☐ Ship</li>"))
        #expect(!html.contains("<img"))
    }

    @Test func fishboneIsPictureThenList() {
        let html = TranscriptExport.notesHTML(notes) { _ in .init(png: Data([1, 2, 3]), width: 520) }
        let img = html.range(of: "<img src=\"data:image/png;base64,AQID\" width=\"520\" alt=\"Why?\">")
        let list = html.range(of: "<li><b>Tests</b>：not run</li>")
        #expect(img != nil && list != nil)
        if let img, let list { #expect(img.lowerBound < list.lowerBound) }
    }

    @Test func emptyNotesGiveNothing() {
        #expect(TranscriptExport.notesHTML(nil).isEmpty)
        #expect(TranscriptExport.notesHTML(MeetingNotes()).isEmpty)
    }
}
