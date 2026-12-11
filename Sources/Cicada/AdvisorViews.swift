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
            .disabled(readingMaterial)
            Text("点「开始」后才收音。云端转写可使用本场主题、人名和术语。参谋会将会议设定、资料和逐字稿交给配置的 AI 服务分析。")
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
                Button("进入会议") {
                    model.enterMeeting(preparedBrief, includeSystem: includeSystem)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(readingMaterial || brief.background.utf8.count > AdvisorMaterial.textLimit)
            }
        }
        .padding(28).frame(width: 490)
        .sheet(item: $editingType) { type in
            AdvisorTypeEditor(draft: type, isNew: !types.all.contains { $0.id == type.id }) { draft in
                selectedTypeID = try types.save(draft).id
            }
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
}

struct AdvisorReadyView: View {
    @ObservedObject var model: AppModel
    let prepared: AppModel.PreparedMeeting

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Text(prepared.brief.resolvedTopic(on: .now)).font(.title3.bold()).lineLimit(2)
                Spacer()
                AdvisorRecordingControls(model: model, prepared: prepared)
            }.padding(18)
            Divider()
            VStack(spacing: 8) {
                Text("待开始").font(.headline)
                Text("点「开始」后，这里会显示原话和参谋建议。")
                    .font(.callout).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct AdvisorRecordingControls: View {
    @ObservedObject var model: AppModel
    var prepared: AppModel.PreparedMeeting?
    @State private var starting = false
    @State private var error: String?

    var body: some View {
        HStack {
            if starting || model.finishingAdvisor { ProgressView().controlSize(.small) }
            Button(startTitle) {
                if prepared != nil { starting = true }
                else if !model.resumeAdvisor() { error = model.listen.statusText }
            }.disabled(starting || model.finishingAdvisor || (prepared == nil && model.advisorPausedAt == nil))
            Button("暂停") { model.pauseAdvisor() }
                .disabled(prepared != nil || model.advisorPausedAt != nil || model.finishingAdvisor)
            Button("结束会议") {
                if prepared != nil { model.endPreparedMeeting() } else { model.requestStop() }
            }.disabled(model.finishingAdvisor)
        }
        .fixedSize()
        .task(id: starting) {
            guard starting, let prepared else { return }
            let replacing = model.store.liveID
            defer { starting = false }
            guard await AVCaptureDevice.requestAccess(for: .audio) else {
                if !Task.isCancelled { error = L("请在系统设置中允许知了使用麦克风") }
                return
            }
            guard !Task.isCancelled else { return }
            if !model.listen.serverHears, !(await Recognition.authorize()) {
                if !Task.isCancelled { error = L("请在系统设置中允许语音识别") }
                return
            }
            guard !Task.isCancelled else { return }
            if !model.startPreparedMeeting(prepared.id, replacing: replacing) { error = model.listen.statusText }
        }
        .alert(Text("会议参谋"), isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("知道了") { error = nil }
        } message: { Text(verbatim: error ?? "") }
    }

    private var startTitle: String {
        if prepared != nil, model.running { return L("结束实时翻译并开始会议") }
        return model.advisorPausedAt == nil ? L("开始") : L("继续")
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

private struct AdvisorItemText: View {
    let item: AdvisorItem

    var body: some View {
        if !item.analysis.isEmpty && !item.action.isEmpty {
            Text(item.analysis).font(.callout).foregroundStyle(.secondary)
        }
        Text(item.action.isEmpty ? item.analysis : item.action).font(.body.weight(.medium))
    }
}

struct AdvisorMeetingView: View {
    @ObservedObject var model: AppModel
    let session: Session
    let record: AdvisorRecord
    let status: String?
    let sharing: Bool
    @State private var jumpTo: String?
    @State private var editingVoice: Int?
    @State private var reviewingMinutes = false
    @State private var asking = false
    @State private var question = ""
    @State private var selectedQuote: AdvisorExcerpt?
    @State private var modelChoice = ""

    private var live: Bool { model.store.liveID == session.id }
    private var listening: Bool { live && model.advisorPausedAt == nil && model.running }
    private var transcriptStart: Date { session.startedAt.addingTimeInterval(live ? model.advisorPausedDuration : 0) }
    private var showMinutes: Bool { !live && !sharing && reviewingMinutes && session.notes?.final == true }

    private func reveal(_ time: Double, lineID: String? = nil) {
        guard let id = TranscriptLine.at(time, in: session.lines, lineID: lineID)?.id else { return }
        reviewingMinutes = false
        if jumpTo == id {
            jumpTo = nil
            DispatchQueue.main.async { jumpTo = id }
        } else { jumpTo = id }
    }

    private func askAbout(_ item: AdvisorItem) {
        if let line = session.lines.last(where: { item.evidence.contains($0.id) }) {
            selectedQuote = AdvisorExcerpt(time: line.t, text: line.shown)
        } else { selectedQuote = nil }
        let followup = L("针对这条建议「\(item.action.isEmpty ? item.analysis : item.action)」，我该怎么回应？")
        question = question.isEmpty ? followup : question + "\n" + followup
        asking = true
    }

    private var transcript: some View {
        let numbers = model.settings.speakerVoices ? SpeakerLabels.numbers(session) : [:]
        return VStack(alignment: .leading, spacing: 10) {
            if !sharing, model.settings.fixMisheard, let pending = model.fixes.asking(in: session.id) {
                FixConfirmCard(line: pending.line, fix: pending.fix, count: pending.of, onAnswer: { yes in
                    model.fixes.answer(pending.fix, yes: yes, in: session.id)
                })
            }
            if !numbers.isEmpty || (model.settings.speakerVoices && SpeakerLabels.singleVoice(session.lines) != nil) {
                SpeakerStrip(model: model, session: session, editing: $editingVoice)
            }
            TranscriptListView(lines: session.lines, topics: [], bilingual: false, live: listening,
                               partialShown: listening && !model.advisorDraft.isEmpty,
                               jumpTo: jumpTo, speakers: numbers, startedAt: session.startedAt,
                               identifying: listening && model.identifyingLanguage,
                               voices: model.settings.speakerVoices ? SpeakerLabels.voiceNumbers(session) : [:],
                               showUnidentifiedSpeakers: model.settings.speakerVoices,
                               marked: editingVoice, places: RecordList.heardBoth(session.lines),
                               settling: live ? model.settling : [], voicePending: live ? model.voicePending : [],
                               onAssign: { ids, voice in model.assignLines(session: session.id, ids, to: voice) },
                               onRevert: sharing ? nil : { line, fix in model.fixes.revert(fix, lineID: line, in: session.id) },
                               onAsk: sharing ? nil : { lines in
                                   guard let first = lines.first else { return }
                                   selectedQuote = AdvisorExcerpt(time: first.t, text: TranscriptParagraphs.join(lines.map(\.shown)))
                                   asking = true
                               }) {
                LivePartialRow(model: model, startedAt: transcriptStart, source: \.advisorDraft, awaitingSpeaker: model.settings.speakerVoices)
            }.equatable()
        }.environment(\.speakerNames, SpeakerLabels.names(session))
    }

    private var suggestions: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                let history = record.history ?? []
                if let status { Text(status).font(.callout).foregroundStyle(.secondary) }
                if !live && !record.final && status == nil {
                    Text(session.lines.isEmpty ? L("等待录音转写") : L("正在整理私人策略"))
                        .font(.callout).foregroundStyle(.secondary)
                }
                let items = live ? record.report.items.filter { item in !history.contains { $0.item == item } } : record.report.items
                if !items.isEmpty && (live || record.final) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        if index > 0 { Divider() }
                        AdvisorItemText(item: item)
                        ForEach(Array(Set(item.evidence)).sorted(), id: \.self) { id in
                            if let line = session.lines.first(where: { $0.id == id }) {
                                Button { reveal(line.t, lineID: line.id) } label: {
                                    Text("\(TranscriptExport.clock(line.t))  \(line.shown)")
                                        .lineLimit(2).font(.caption)
                                }.buttonStyle(.link)
                            }
                        }
                        Button("追问这条建议") { askAbout(item) }.buttonStyle(.link).font(.caption)
                    }
                } else if status == nil && (record.final || (live && history.isEmpty)) {
                    Text(record.final ? L("没有需要跟进的事项") : L("听到需要留意的发言时，会在这里提示"))
                        .font(.callout).foregroundStyle(.secondary)
                }
                if !history.isEmpty {
                    if !live {
                        Divider()
                        Text("现场建议").font(.headline)
                    }
                    ForEach(history.indices.reversed(), id: \.self) { index in
                        let moment = history[index]
                        VStack(alignment: .leading, spacing: 5) {
                            if index != history.indices.last { Divider() }
                            HStack {
                                Button(TranscriptExport.clock(moment.time)) { reveal(moment.time) }.buttonStyle(.link)
                                Spacer()
                                Button("追问这条建议") { askAbout(moment.item) }.buttonStyle(.link).font(.caption)
                            }
                            AdvisorItemText(item: moment.item)
                            let cited = session.lines.filter { moment.item.evidence.contains($0.id) }
                            if moment.principleStart != nil {
                                FlowLayout(spacing: 6) {
                                    ForEach(cited) { line in
                                        Button(TranscriptExport.clock(line.t)) { reveal(line.t, lineID: line.id) }
                                            .buttonStyle(.link).font(.caption.monospacedDigit())
                                            .help(line.shown).accessibilityHint(Text(verbatim: line.shown))
                                    }
                                }
                            } else {
                                ForEach(Array(moment.quotes.enumerated()), id: \.offset) { offset, quote in
                                    Button { reveal(cited.indices.contains(offset) ? cited[offset].t : moment.time) } label: {
                                        Text(verbatim: quote).font(.caption)
                                    }.buttonStyle(.link)
                                }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(16)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                if listening {
                    LiveDot()
                    Text(model.listeningSourceLabel).font(.caption).foregroundStyle(.secondary)
                } else if live {
                    Text("已暂停").font(.caption).foregroundStyle(.secondary)
                }
                Text(session.displayTitle).font(.title3.bold()).lineLimit(2)
                Spacer()
                if sharing { Label("仅显示原话", systemImage: "rectangle.on.rectangle").font(.caption).foregroundStyle(.secondary) }
                if live {
                    AdvisorRecordingControls(model: model)
                } else if !sharing, session.notes?.final == true {
                    Button(showMinutes ? L("文字记录") : L("会议纪要")) { reviewingMinutes.toggle() }
                }
            }.padding(18)
            if listening, model.modelBlocked || model.roomMicSilent || model.problem != nil {
                Text(model.problem ?? model.listen.statusText).font(.callout).foregroundStyle(.secondary).padding(.horizontal)
            } else if listening, model.listen.realtimeFallback || model.roomListen.realtimeFallback {
                Text("实时连接中断，暂用云端分段转写").font(.callout).foregroundStyle(.secondary).padding(.horizontal)
            }
            if live, let ending = model.ending { MeetingEndingStrip(model: model, pending: ending, compact: true).padding(.horizontal) }
            Divider()
            GeometryReader { geo in
                HStack(alignment: .top, spacing: 0) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(showMinutes ? L("会议纪要") : L("文字记录")).font(.headline)
                        if !live, !sharing, record.brief.kind == .training {
                            TrainingActions(model: model, id: session.id, engine: model.notes)
                        }
                        if showMinutes, let notes = session.notes {
                            ScrollView {
                                NotesContentView(notes: SpeakerLabels.named(notes, SpeakerLabels.names(session)),
                                                 document: true, endedAt: session.endedAt?.timeIntervalSince(session.startedAt),
                                                 onJump: reveal)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                if record.brief.kind != .training, notes.conclusions.contains(where: { $0.source == nil }) {
                                    RegenerateMinutesButton(engine: model.notes, sessionID: session.id)
                                }
                            }
                        } else {
                            transcript
                        }
                    }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    if !sharing {
                        Divider()
                        VStack(alignment: .leading, spacing: 0) {
                            Picker("会议参谋", selection: $asking) {
                                Text(live ? L("现场建议") : L("私人策略")).tag(false)
                                Text("问参谋").tag(true)
                            }.pickerStyle(.segmented).labelsHidden().padding(12)
                            Divider()
                            if asking {
                                AdvisorDiscussionView(session: session, record: record, advisor: model.advisor,
                                                      ling: model.ling, settings: model.settings, draft: $question,
                                                      selected: $selectedQuote, modelChoice: $modelChoice,
                                                      openSettings: { model.openSettings(.ai) }, reveal: { reveal($0) })
                            } else { suggestions }
                        }.frame(width: max(130, geo.size.width * 0.40))
                    }
                }
            }
        }
    }
}
