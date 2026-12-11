import AppKit
import SwiftUI

struct TrainingReadingView: View {
    let documents: TrainingDocuments
    @State private var people = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("会议纪要", selection: $people) {
                Text("培训学习资料").tag(false)
                Text("负责人要求与学员发言").tag(true)
            }.pickerStyle(.segmented)
            ForEach(Array((people ? documents.participants : documents.study).components(separatedBy: .newlines).enumerated()), id: \.offset) { _, row in
                if !row.isEmpty {
                    let level = row.prefix(while: { $0 == "#" }).count
                    let body = level == 0 ? row : String(row.dropFirst(level)).trimmingCharacters(in: .whitespaces)
                    Text((try? AttributedString(markdown: body, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(body))
                        .font(level == 0 ? .body : .headline).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct TrainingActions: View {
    let model: AppModel
    let id: String
    @ObservedObject var engine: NotesEngine
    @State private var choosing = false

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                RegenerateMinutesButton(engine: engine, sessionID: id)
                if let key = model.store.session(id)?.notes?.training?.inputSignature, key.count == 64, key.allSatisfy(\.isHexDigit) {
                    Button("会后逐字稿") {
                        NSWorkspace.shared.open(model.store.folder(id).appendingPathComponent("private/training").appendingPathComponent(key + ".md"))
                    }.buttonStyle(.link)
                }
                Button("合并培训场次…") { choosing = true }.buttonStyle(.link)
            }
            if let problem = engine.trainingErrors[id] { Text(problem).font(.caption).foregroundStyle(.secondary) }
        }
        .sheet(isPresented: $choosing) { TrainingSelection(model: model, initial: id) }
    }
}

private struct TrainingSelection: View {
    @ObservedObject var model: AppModel
    let initial: String
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<String> = []
    @State private var running = false
    @State private var error: String?

    private var available: [Session] {
        model.store.sessions.filter { $0.endedAt != nil && $0.importing != true && model.notes.isTraining($0.id) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("合并培训场次").font(.headline)
            ScrollView {
                VStack(alignment: .leading) {
                    ForEach(available) { s in
                        Toggle(isOn: Binding(get: { selected.contains(s.id) }, set: { on in
                            if on { selected.insert(s.id) } else { selected.remove(s.id) }
                        })) { Text(verbatim: FolderExportFormat.stem(s)) }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.disabled(running)
            if let error { Text(error).font(.caption).foregroundStyle(.secondary) }
            HStack {
                if running { ProgressView().controlSize(.small); Text("正在整理纪要…") }
                Spacer()
                Button("取消") { dismiss() }.disabled(running)
                Button("合并并导出…", action: export).disabled(running || selected.count < 2)
            }
        }.padding(20).frame(minWidth: 460, minHeight: 280)
        .onAppear { selected = [initial] }
        .interactiveDismissDisabled(running)
    }

    private func export() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        let sessions = available.filter { selected.contains($0.id) }.compactMap { s in model.advisor.records[s.id].map { (s, $0.brief) } }
        guard sessions.count >= 2 else { return }
        let review = model.settings.trainingReview, hearing = model.settings.trainingHearing, language = model.notes.language(initial)
        error = nil
        running = true
        Task {
            defer { running = false }
            let scoped = folder.startAccessingSecurityScopedResource()
            defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
            do {
                let stage = folder.appendingPathComponent(".cicada-" + UUID().uuidString, isDirectory: true)
                try FileManager.default.createDirectory(at: stage, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
                defer { try? FileManager.default.removeItem(at: stage) }
                let docs = try await model.trainingMinutes.write(sessions, review: review, hearing: hearing, language: language, exportInput: stage)
                try docs.write(to: stage)
                let base = FolderExportFormat.safeName(docs.title)
                let stem = base.isEmpty ? L("培训学习资料") : base
                var destination = folder.appendingPathComponent(stem, isDirectory: true)
                var index = 1
                while FileManager.default.fileExists(atPath: destination.path) {
                    index += 1
                    destination = folder.appendingPathComponent("\(stem) \(index)", isDirectory: true)
                }
                try FileManager.default.moveItem(at: stage, to: destination)
                NSWorkspace.shared.activateFileViewerSelecting([destination])
                dismiss()
            } catch { self.error = error.localizedDescription }
        }
    }
}
