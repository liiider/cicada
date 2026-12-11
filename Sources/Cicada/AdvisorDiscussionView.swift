import SwiftUI

struct AdvisorDiscussionView: View {
    let session: Session
    let record: AdvisorRecord
    @ObservedObject var advisor: MeetingAdvisor
    @ObservedObject var ling: LingClient
    @ObservedObject var settings: AppSettings
    @Binding var draft: String
    @Binding var selected: AdvisorExcerpt?
    @Binding var modelChoice: String
    let openSettings: () -> Void
    let reveal: (Double) -> Void
    @State private var showingContext = false

    private var pending: AdvisorPendingQuestion? { advisor.pendingQuestions[session.id] }
    private var waiting: Bool { pending != nil && pending?.error == nil }
    private var config: AIConfig { settings.aiConfig }
    private var models: [String] { ling.discussionModels }
    private var modelName: String { models.contains(modelChoice) ? modelChoice : models.first ?? "" }
    private var configured: Bool { !config.notesBadAddress && config.forNotes.base != nil && ling.notesKey != nil && !modelName.isEmpty }
    private var hasContext: Bool { !session.lines.isEmpty || session.notes?.isEmpty == false }

    private func send(_ text: String, quote: AdvisorExcerpt?) {
        guard configured, !waiting, hasContext, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let model = modelName
        let service = config
        Task {
            await advisor.discuss(session.id, question: text, selected: quote, model: model) { prompt in
                guard ling.config() == service else { throw LingClient.Failure.noKey }
                return try await ling.discussMeeting(prompt, model: model)
            }
        }
    }

    private var history: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    ForEach(record.conversation ?? []) { turn in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(verbatim: turn.question).font(.body.weight(.semibold)).textSelection(.enabled)
                            if let quote = turn.selected { Text(verbatim: quote.label).lineLimit(2).font(.caption).foregroundStyle(.secondary) }
                            Text(verbatim: turn.answer).textSelection(.enabled)
                            ForEach(turn.sources.indices, id: \.self) { i in
                                let source = turn.sources[i]
                                Button { reveal(source.time) } label: {
                                    Text(verbatim: source.label).lineLimit(2).font(.caption)
                                }.buttonStyle(.link)
                            }
                            Text(verbatim: turn.model).font(.caption2).foregroundStyle(.secondary)
                        }
                        Divider()
                    }
                    if let pending {
                        Text(verbatim: pending.question).font(.body.weight(.semibold))
                        if let error = pending.error {
                            Text(verbatim: error).font(.callout).foregroundStyle(.secondary)
                            Button("重试") { send(pending.question, quote: pending.selected) }.disabled(!configured)
                        } else { ProgressView().controlSize(.small).accessibilityLabel(Text("正在回答")) }
                    } else if record.conversation?.isEmpty != false {
                        Text(hasContext ? L("可以问刚才谈了什么，或接下来怎么回应。") : L("有了会议纪要或原话就能提问。"))
                            .font(.callout).foregroundStyle(.secondary)
                    }
                    Color.clear.frame(height: 1).id("end")
                }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
            }
            .onAppear { proxy.scrollTo("end", anchor: .bottom) }
            .onChange(of: record.conversation?.count) { _, _ in proxy.scrollTo("end", anchor: .bottom) }
            .onChange(of: pending?.id) { _, _ in proxy.scrollTo("end", anchor: .bottom) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if configured {
                    Picker("模型", selection: Binding(get: { modelName }, set: { modelChoice = $0 })) {
                        ForEach(models, id: \.self) { Text(verbatim: $0).tag($0) }
                    }.lineLimit(1).help(config.forNotes.base?.host ?? config.provider.name)
                } else {
                    Button("AI 服务", action: openSettings)
                }
            }.padding(12)
            history.frame(maxHeight: .infinity)
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                if let selected {
                    HStack {
                        Text(verbatim: selected.label).lineLimit(2).font(.caption)
                        Spacer()
                        Button { self.selected = nil } label: { Image(systemName: "xmark.circle") }
                            .buttonStyle(.plain).accessibilityLabel(Text("移除引用"))
                    }
                }
                Button("查看本次上下文") { showingContext = true }.buttonStyle(.link).font(.caption)
                    .popover(isPresented: $showingContext) {
                        let context = AdvisorDiscussionContext(session: session, selected: selected, question: draft, previousQuestion: record.conversation?.last?.question)
                        ScrollView {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("会议纪要").font(.headline)
                                Text(verbatim: context.minutes.isEmpty ? L("尚无会议纪要") : context.minutes).textSelection(.enabled)
                                Text("最近原话（\(context.recent.count) 条）").font(.headline)
                                ForEach(context.recent.indices, id: \.self) { i in Text(verbatim: context.recent[i].label).textSelection(.enabled) }
                                if !context.historical.isEmpty {
                                    Text("与问题相关的较早发言").font(.headline)
                                    ForEach(context.historical.indices, id: \.self) { i in Text(verbatim: context.historical[i].label).textSelection(.enabled) }
                                }
                                if let selected {
                                    Text("引用的原话").font(.headline)
                                    Text(verbatim: selected.label).textSelection(.enabled)
                                }
                                if let history = record.conversation, !history.isEmpty {
                                    Text("最近 \(min(3, history.count)) 轮问答").font(.headline)
                                    ForEach(history.suffix(3)) { exchange in
                                        Text(verbatim: String(exchange.question.prefix(2000))).font(.callout.weight(.semibold))
                                        if let quote = exchange.selected { Text(verbatim: quote.label).font(.caption) }
                                        Text(verbatim: String(exchange.answer.prefix(2000))).font(.callout)
                                    }
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading).padding()
                        }.frame(width: 340, height: 320)
                    }
                TextField("问一个关于这场会议的问题", text: $draft, axis: .vertical)
                    .textFieldStyle(.roundedBorder).lineLimit(2...5)
                HStack {
                    Spacer()
                    Button("发送") {
                        send(draft, quote: selected)
                        draft = ""
                        selected = nil
                    }.keyboardShortcut(.return, modifiers: .command)
                        .disabled(!configured || !hasContext || waiting || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }.padding(12)
        }
        .task(id: config) { await ling.loadDiscussionModels() }
        .onChange(of: config) { _, _ in modelChoice = "" }
    }
}
