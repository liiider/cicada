import SwiftUI

enum MainPage: Equatable {
    case home, records, prepare, advisorReady, advisor(String)

    func isPrivate(sharing: Bool) -> Bool {
        switch self {
        case .prepare, .advisorReady: true
        case .advisor: !sharing
        default: false
        }
    }
}

enum RecordKind: CaseIterable {
    case all, translation, advisor, imported

    var title: String {
        switch self {
        case .all: L("全部记录")
        case .translation: L("实时翻译")
        case .advisor: L("会议参谋")
        case .imported: L("导入的文件")
        }
    }

    static func kind(of session: Session, hasAdvice: Bool) -> Self {
        if hasAdvice { return .advisor }
        return session.sourceFile == nil ? .translation : .imported
    }
}

enum WorkspaceEntry: CaseIterable {
    case translation, advisor, records

    var title: String {
        switch self {
        case .translation: L("实时翻译")
        case .advisor: L("会议参谋")
        case .records: L("会议记录")
        }
    }

    var symbol: String {
        switch self {
        case .translation: "captions.bubble"
        case .advisor: "lightbulb"
        case .records: "folder"
        }
    }

    var detail: String {
        switch self {
        case .translation: L("听双语字幕，用自己的语言发言")
        case .advisor: L("带着目标开会，查看原话和私人建议")
        case .records: L("查看纪要、搜索原话、回放录音")
        }
    }

    @MainActor func open(in model: AppModel) {
        switch self {
        case .translation: model.openTranslation()
        case .advisor: model.prepareMeeting()
        case .records: model.openRecords()
        }
    }

    @MainActor func isLive(in model: AppModel) -> Bool {
        model.running && self == (model.liveAdvisorID == nil ? .translation : .advisor)
    }
}

struct HomeView: View {
    @ObservedObject var model: AppModel
    @State private var hovered: WorkspaceEntry?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                BrandMark(size: 42)
                Text("知了").font(.system(size: 28, weight: .bold))
            }
            .padding(.bottom, 24)
            ForEach(WorkspaceEntry.allCases, id: \.self) { item in
                if item != .translation { Divider() }
                entry(item)
            }
        }
        .frame(maxWidth: 490).padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Palette.ink)
    }

    private func entry(_ item: WorkspaceEntry) -> some View {
        Button { item.open(in: model) } label: {
            HStack(spacing: 18) {
                Image(systemName: item.symbol).font(.system(size: 26)).frame(width: 40)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(item.title).font(.system(size: 20, weight: .semibold))
                        if item.isLive(in: model) { LiveDot(); Text("正在记录").font(.caption).foregroundStyle(Palette.accentInk) }
                    }
                    Text(item.detail).font(.system(size: 13)).foregroundStyle(Palette.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Palette.secondary)
            }
            .padding(.horizontal, 8).padding(.vertical, 16)
            .background(hovered == item ? Palette.fill : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 ? item : nil }
        .accessibilityLabel(item.title).accessibilityHint(item.detail)
        .accessibilityValue(item.isLive(in: model) ? L("正在记录") : "")
        .disabled(item != .records && model.finishingAdvisor)
    }
}

struct WorkspaceNavigation: View {
    @ObservedObject var model: AppModel
    @State private var hovered: String?

    private var selection: WorkspaceEntry? {
        switch model.page {
        case .prepare, .advisorReady: .advisor
        case .advisor(let id): id == model.liveAdvisorID ? .advisor : .records
        case .records: .records
        case .home: nil
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            link(L("首页"), symbol: "house") { model.page = .home }
            Divider().frame(width: 24).padding(.vertical, 5)
            ForEach(WorkspaceEntry.allCases, id: \.self) { item in
                link(item.title, symbol: item.symbol, selected: selection == item, live: item.isLive(in: model)) {
                    item.open(in: model)
                }
                .disabled(item != .records && model.finishingAdvisor)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 8).frame(width: 56)
        .accessibilityElement(children: .contain)
    }

    private func link(_ title: String, symbol: String, selected: Bool = false, live: Bool = false,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Palette.ink : Palette.secondary)
                .frame(width: 38, height: 36)
                .background(RoundedRectangle(cornerRadius: 8).fill(selected ? Palette.line : hovered == symbol ? Palette.fill : .clear))
                .overlay(alignment: .topTrailing) {
                    if live { Circle().fill(Palette.accent).frame(width: 6, height: 6).padding(4) }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 ? symbol : nil }
        .help(title).accessibilityLabel(title)
        .accessibilityValue(live ? L("正在记录") : "")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
