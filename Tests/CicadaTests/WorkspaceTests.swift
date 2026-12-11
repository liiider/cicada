import Foundation
import Testing
@testable import Cicada

struct WorkspaceTests {
    @Test func oldRecordsAreClassifiedWithoutChangingTheSession() throws {
        let data = Data(#"{"id":"legacy","title":"Review","startedAt":0,"lines":[],"hasAudio":false}"#.utf8)
        var session = try JSONDecoder().decode(Session.self, from: data)
        #expect(RecordKind.kind(of: session, hasAdvice: false) == .translation)
        #expect(RecordKind.kind(of: session, hasAdvice: true) == .advisor)
        session.sourceFile = "Agenda.m4a"
        #expect(RecordKind.kind(of: session, hasAdvice: false) == .imported)
    }

    @Test func sharingKeepsPreparationPrivate() {
        for sharing in [true, false] {
            #expect(MainPage.prepare.isPrivate(sharing: sharing))
            #expect(MainPage.advisorReady.isPrivate(sharing: sharing))
            #expect(!MainPage.home.isPrivate(sharing: sharing))
            #expect(!MainPage.records.isPrivate(sharing: sharing))
            #expect(MainPage.advisor("history").isPrivate(sharing: sharing) == !sharing)
        }
    }

    @MainActor @Test func advisorAudioDoesNotChangeTheTranslationDefault() {
        let settings = AppSettings()
        let original = settings.listenSource
        settings.meetingListenSource = "room"
        #expect(settings.listensToRoom && !settings.hearsBoth)
        settings.meetingListenSource = "both"
        #expect(settings.hearsBoth && settings.hearsRoom && !settings.listensToRoom)
        #expect(settings.listenSource == original)
        settings.meetingListenSource = nil
        #expect(settings.activeListenSource == original)
    }
}
