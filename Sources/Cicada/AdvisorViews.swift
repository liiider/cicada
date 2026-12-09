import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

struct AdvisorSetupView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var ling: LingClient
    @StateObject private var types = AdvisorTypes()
    @State private var selectedTypeID = AdvisorKind.weekly.rawValue
    @State private var editingType: AdvisorType?
    @State private var brief = AdvisorBrief()
    @State private var includeSystem = false
    @State private var choosingMaterial = false
    @State private var readingMaterial = false
    @State private var starting = false
    @State private var error: String?

    private var selectedType: AdvisorType {
        types.all.first { $0.id == selectedTypeID } ?? .standard(.weekly)
    }

    private var preparedBrief: AdvisorBrief {
        var prepared = brief
        prepared.kind = selectedType.base
        prepared.meetingType = selectedType
        return prepared
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("准备会议").font(.title2.bold())
            Form {
                LabeledContent("会议类型") {
                    HStack {
                        Picker("会议类型", selection: $selectedTypeID) {
                            ForEach(types.all) { type in Text(verbatim: type.name).tag(type.id) }
                        }.labelsHidden()
                        Menu("管理类型") {
                            Button("新增类型…") { editingType = AdvisorType() }
                            Button("编辑当前类型…") { editingType = selectedType }
                            Button("复制为新类型…") { editingType = selectedType.copyForEditing() }
                        }.fixedSize()
                    }
                }
                Picker("会议语言", selection: Binding(get: {
                    brief.inputMode(source: model.settings.sourceMode, myLanguage: model.settings.myLanguage).fixedLanguage?.locale ?? "auto"
                }, set: { brief.spokenLocale = $0 })) {
                    ForEach(sourceLanguages, id: \.locale) { Text(verbatim: $0.name).tag($0.locale) }
                    Text("自动识别").tag("auto")
                }
                TextField("主题（选填）", text: $brief.topic, prompt: Text(verbatim: preparedBrief.resolvedTopic(on: .now)))
                LabeledContent("会前资料") {
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("会前资料", text: $brief.background, prompt: Text(verbatim: selectedType.base.materialHint), axis: .vertical)
                            .labelsHidden().lineLimit(3...6).frame(maxWidth: .infinity)
                        HStack {
                            Button("导入文件…") { choosingMaterial = true }
                            if readingMaterial { ProgressView().controlSize(.small) }
                        }
                    }
                }
                TextField("参会人", text: $brief.people, prompt: Text("姓名、角色或沟通习惯（可选）"), axis: .vertical).lineLimit(2...4)
                if !Recognition.legacy {
                    Toggle("同时听电脑声音", isOn: $includeSystem)
                }
            }
            .textFieldStyle(.roundedBorder)
            .disabled(starting || readingMaterial)
            Text("麦克风会持续收音。会议设定、会前资料和逐字稿将交给你配置的 AI 服务分析。")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if ling.needsNotesSetup {
                HStack {
                    Text("请配置可用的 AI 服务以生成建议").font(.callout)
                    Button("AI 服务") { model.openSettings(.ai) }.buttonStyle(.link)
                }
            }
            if brief.background.utf8.count > AdvisorMaterial.textLimit {
                Text(verbatim: AdvisorMaterial.ImportError.tooLarge.localizedDescription).font(.callout).foregroundStyle(Palette.accentInk)
            } else if let error { Text(error).font(.callout).foregroundStyle(Palette.accentInk) }
            HStack {
                Spacer()
                Button("取消") { model.page = .home }.keyboardShortcut(.cancelAction)
                Button(model.running ? L("结束实时翻译并开始会议") : L("开始会议")) {
                    starting = true
                }
                .keyboardShortcut(.defaultAction)
                .disabled(starting || readingMaterial || brief.background.utf8.count > AdvisorMaterial.textLimit)
            }
        }
        .padding(28).frame(width: 490)
        .sheet(item: $editingType) { type in
            AdvisorTypeEditor(draft: type, isNew: !types.all.contains { $0.id == type.id }) { draft in
                selectedTypeID = try types.save(draft).id
            }
        }
        .task(id: starting) {
            if starting { await start(replacing: model.store.liveID) }
        }
        .fileImporter(isPresented: $choosingMaterial, allowedContentTypes: [
            UTType(filenameExtension: "md") ?? UTType(importedAs: "net.daringfireball.markdown"), .plainText, .pdf,
            UTType(filenameExtension: "docx") ?? UTType(importedAs: "org.openxmlformats.wordprocessingml.document")
        ], allowsMultipleSelection: true) { result in
            do {
                let urls = try result.get()
                error = nil
                readingMaterial = true
                Task {
                    defer { readingMaterial = false }
                    do { brief.background = try await AdvisorMaterial.importing(urls, into: brief.background) }
                    catch { self.error = error.localizedDescription }
                }
            } catch let failure as CocoaError where failure.code == .userCancelled {
                return
            } catch { self.error = error.localizedDescription }
        }
    }

    @MainActor private func start(replacing sessionID: String?) async {
        defer { starting = false }
        guard await AVCaptureDevice.requestAccess(for: .audio) else {
            error = L("请在系统设置中允许知了使用麦克风")
            return
        }
        if !model.listen.serverHears, !(await Recognition.authorize()) {
            error = L("请在系统设置中允许语音识别")
            return
        }
        guard !Task.isCancelled, model.page == .prepare else { return }
        if !model.startMeeting(preparedBrief, includeSystem: includeSystem, replacing: sessionID) { error = model.listen.statusText }
    }
}

struct AdvisorTypeEditor: View {
    @State var draft: AdvisorType
    let isNew: Bool
    let save: (AdvisorType) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(isNew ? L("新增会议类型") : L("编辑会议类型")).font(.title2.bold())
            TextField("类型名称", text: $draft.name, prompt: Text("例如：向领导汇报")).textFieldStyle(.roundedBorder)
            VStack(alignment: .leading, spacing: 6) {
                Text("参谋怎么帮我").font(.headline)
                TextEditor(text: $draft.guidance)
                    .font(.body).padding(4).frame(height: 145)
                    .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(.quaternary).allowsHitTesting(false) }
                    .accessibilityLabel(Text("参谋怎么帮我"))
            }
            if let error { Text(error).font(.callout).foregroundStyle(Palette.accentInk) }
            HStack {
                if let kind = AdvisorKind(rawValue: draft.id) {
                    Button("恢复默认") {
                        draft = .standard(kind)
                        error = nil
                    }
                }
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("保存") {
                    do { try save(draft); dismiss() }
                    catch { self.error = error.localizedDescription }
                }.keyboardShortcut(.defaultAction)
                .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                          draft.guidance.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24).frame(width: 460)
    }
}

struct AdvisorMeetingView: View {
    @ObservedObject var model: AppModel
    let session: Session
    let record: AdvisorRecord
    let status: String?
    let sharing: Bool
    @State private var jumpTo: Double?
    @State private var editingVoice: Int?
    @State private var reviewingMinutes = false
    @State private var showingHistory = false

    private var live: Bool { model.store.liveID == session.id }
    private var showMinutes: Bool { !live && !sharing && reviewingMinutes && session.notes?.final == true }

    private func reveal(_ time: Double) {
        reviewingMinutes = false
        jumpTo = time
    }

    private var transcript: some View {
        let numbers = model.settings.speakerVoices ? SpeakerLabels.numbers(session) : [:]
        return VStack(alignment: .leading, spacing: 10) {
            if !numbers.isEmpty || (model.settings.speakerVoices && SpeakerLabels.singleVoice(session.lines) != nil) {
                SpeakerStrip(model: model, session: session, editing: $editingVoice)
            }
            TranscriptListView(lines: session.lines, topics: [], bilingual: false, live: live,
                               partialShown: live && !model.advisorDraft.isEmpty,
                               jumpTo: jumpTo, speakers: numbers, startedAt: session.startedAt,
                               identifying: live && model.identifyingLanguage,
                               voices: model.settings.speakerVoices ? SpeakerLabels.voiceNumbers(session) : [:],
                               showUnidentifiedSpeakers: model.settings.speakerVoices,
                               marked: editingVoice, places: RecordList.heardBoth(session.lines),
                               settling: live ? model.settling : [], voicePending: live ? model.voicePending : [],
                               onAssign: { ids, voice in model.assignLines(session: session.id, ids, to: voice) },
                               onRevert: { line, fix in model.fixes.revert(fix, lineID: line, in: session.id) }) {
                LivePartialRow(model: model, startedAt: session.startedAt, source: \.advisorDraft, awaitingSpeaker: model.settings.speakerVoices)
            }.equatable()
        }.environment(\.speakerNames, SpeakerLabels.names(session))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                if live {
                    LiveDot()
                    Text(model.listeningSourceLabel).font(.caption).foregroundStyle(.secondary)
                }
                Text(session.displayTitle).font(.title3.bold()).lineLimit(2)
                Spacer()
                if sharing { Label("仅显示原话", systemImage: "rectangle.on.rectangle").font(.caption).foregroundStyle(.secondary) }
                if live {
                    if model.finishingAdvisor { ProgressView().controlSize(.small) }
                    Button("结束会议") { model.requestStop() }.buttonStyle(.plain).disabled(model.finishingAdvisor)
                } else if !sharing, session.notes?.final == true {
                    Button(showMinutes ? L("文字记录") : L("会议纪要")) { reviewingMinutes.toggle() }
                }
            }.padding(18)
            if live, model.modelBlocked || model.roomMicSilent || model.problem != nil {
                Text(model.problem ?? model.listen.statusText).font(.callout).foregroundStyle(.secondary).padding(.horizontal)
            } else if live, model.listen.realtimeFallback || model.roomListen.realtimeFallback {
                Text("实时连接中断，暂用云端分段转写").font(.callout).foregroundStyle(.secondary).padding(.horizontal)
            }
            if live, let ending = model.ending { MeetingEndingStrip(model: model, pending: ending, compact: true).padding(.horizontal) }
            Divider()
            GeometryReader { geo in
                HStack(alignment: .top, spacing: 0) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(showMinutes ? L("会议纪要") : L("文字记录")).font(.headline)
                        if showMinutes, let notes = session.notes {
                            ScrollView {
                                NotesContentView(notes: SpeakerLabels.named(notes, SpeakerLabels.names(session)),
                                                 document: true, endedAt: session.endedAt?.timeIntervalSince(session.startedAt),
                                                 onJump: reveal)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        } else {
                            transcript
                        }
                    }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    if !sharing {
                        Divider()
                        ScrollView {
                            VStack(alignment: .leading, spacing: 14) {
                                Label("私人策略", systemImage: "lock")
                                    .font(.headline)
                                if let status { Text(status).font(.callout).foregroundStyle(.secondary) }
                                if !live && !record.final && status == nil {
                                    Text(session.lines.isEmpty ? L("等待录音转写") : L("正在整理私人策略"))
                                        .font(.callout).foregroundStyle(.secondary)
                                }
                                if !record.report.items.isEmpty && (live || record.final) {
                                    ForEach(Array(record.report.items.enumerated()), id: \.offset) { index, item in
                                        if index > 0 { Divider() }
                                        Text(item.analysis).font(.callout).foregroundStyle(.secondary)
                                        Text(item.action).font(.body.weight(.medium))
                                        ForEach(Array(Set(item.evidence)).sorted(), id: \.self) { id in
                                            if let line = session.lines.first(where: { $0.id == id }) {
                                                Button { reveal(line.t) } label: {
                                                    Text("\(TranscriptExport.clock(line.t))  \(line.shown)")
                                                        .lineLimit(2).font(.caption)
                                                }.buttonStyle(.link)
                                            }
                                        }
                                    }
                                } else if status == nil && (live || record.final) {
                                    Text(record.final ? L("没有需要跟进的事项") : L("听到需要留意的发言时，会在这里提示"))
                                        .font(.callout).foregroundStyle(.secondary)
                                }
                                if let history = record.history, !history.isEmpty {
                                    Divider()
                                    DisclosureGroup("现场建议", isExpanded: $showingHistory) {
                                        ForEach(Array(history.enumerated()), id: \.offset) { index, moment in
                                            VStack(alignment: .leading, spacing: 5) {
                                                if index > 0 { Divider() }
                                                Button(TranscriptExport.clock(moment.time)) { reveal(moment.time) }.buttonStyle(.link)
                                                Text(moment.item.analysis).font(.callout).foregroundStyle(.secondary)
                                                Text(moment.item.action).font(.body.weight(.medium))
                                                ForEach(moment.quotes, id: \.self) { Text(verbatim: $0).font(.caption).foregroundStyle(.secondary) }
                                            }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 4)
                                        }
                                    }
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(16)
                        }.frame(width: max(130, geo.size.width * 0.40))
                    }
                }
            }
        }
    }
}
