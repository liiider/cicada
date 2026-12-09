import Foundation

struct AdvisorType: Codable, Equatable, Identifiable {
    var id = UUID().uuidString
    var name = ""
    var guidance = ""
    var base = AdvisorKind.other

    private static let localizedGuidance: [String: String] = {
        guard let locale = Bundle.main.preferredLocalizations.first,
              let url = Bundle.main.url(forResource: "AdvisorGuidance", withExtension: "json", subdirectory: "\(locale).lproj"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }()

    static func standard(_ kind: AdvisorKind) -> Self {
        Self(id: kind.rawValue, name: kind.title, guidance: localizedGuidance[kind.rawValue] ?? kind.focus, base: kind)
    }

    func copyForEditing() -> Self {
        Self(name: "", guidance: guidance, base: base)
    }
}

@MainActor
final class AdvisorTypes: ObservableObject {
    @Published private var saved: [AdvisorType] = []
    private let url: URL

    init(url: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent(DevBuild.supportFolder).appendingPathComponent("advisor-types.json")) {
        self.url = url
        saved = (try? read()) ?? []
    }

    var all: [AdvisorType] {
        AdvisorKind.allCases.map { kind in saved.first { $0.id == kind.rawValue } ?? .standard(kind) }
            + saved.filter { AdvisorKind(rawValue: $0.id) == nil }
    }

    enum SaveError: LocalizedError {
        case missing, duplicate
        var errorDescription: String? {
            switch self {
            case .missing: L("请填写类型名称和参谋说明")
            case .duplicate: L("已有同名会议类型，请换一个名称")
            }
        }
    }

    private func read() throws -> [AdvisorType] {
        do { return try JSONDecoder().decode([AdvisorType].self, from: Data(contentsOf: url)) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile { return [] }
    }

    @discardableResult
    func save(_ draft: AdvisorType) throws -> AdvisorType {
        var type = draft
        type.name = type.name.trimmingCharacters(in: .whitespacesAndNewlines)
        type.guidance = type.guidance.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !type.name.isEmpty, !type.guidance.isEmpty else { throw SaveError.missing }
        var latest = try read()
        let builtinNames = AdvisorKind.allCases.map(AdvisorType.standard)
        guard !(latest + builtinNames).contains(where: { $0.id != type.id && $0.name.localizedCaseInsensitiveCompare(type.name) == .orderedSame }) else {
            throw SaveError.duplicate
        }
        if let index = latest.firstIndex(where: { $0.id == type.id }) {
            latest[index] = type
        } else {
            latest.append(type)
        }
        if let kind = AdvisorKind(rawValue: type.id), type == .standard(kind) { latest.removeAll { $0.id == type.id } }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(latest).write(to: url, options: .atomic)
        saved = latest
        return type
    }
}
