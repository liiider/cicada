import Foundation

actor LocalWhisper {
    static let shared = LocalWhisper()

    static let modelURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Cicada/Models/Whisper/ggml-large-v3-turbo.bin")

    private static var executable: URL? {
        ["/opt/homebrew/bin/whisper-cli", "/usr/local/bin/whisper-cli"]
            .first(where: FileManager.default.isExecutableFile(atPath:)).map(URL.init(fileURLWithPath:))
    }

    static var installed: Bool {
        executable != nil && FileManager.default.isReadableFile(atPath: modelURL.path)
    }

    private struct Output: Decodable {
        struct Result: Decodable { let language: String }
        struct Segment: Decodable { let text: String }
        let result: Result
        let transcription: [Segment]
    }

    func transcribe(_ wav: Data, seconds: Double, language: String?, meeting: MeetingSpeechContext? = nil, background: Bool = false) throws -> CloudHeard? {
        try Task.checkCancellation()
        guard let tool = Self.executable, Self.installed else { throw CocoaError(.fileNoSuchFile) }
        let files = FileManager.default
        let directory = files.temporaryDirectory.appendingPathComponent("cicada-whisper-" + UUID().uuidString)
        try files.createDirectory(at: directory, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? files.removeItem(at: directory) }
        let input = directory.appendingPathComponent("input.wav")
        let output = directory.appendingPathComponent("result")
        try wav.write(to: input)
        let code = language?.split(separator: "-").first.map(String.init) ?? "auto"
        let process = Process()
        process.executableURL = tool
        if background { process.qualityOfService = .utility }
        var args = ["-m", Self.modelURL.path, "-l", code, "-t", background ? "4" : "6", "-oj", "-of", output.path, "-f", input.path]
        var context = meeting?.keywords.joined(separator: "、") ?? ""
        if language == "zh-CN" { context = "以下是简体中文逐字稿。" + context }
        if !context.isEmpty { args += ["--prompt", String(context.prefix(320))] }
        process.arguments = args
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        let deadline = ContinuousClock.now.advanced(by: .seconds(background ? max(60, seconds * 2) : 60))
        while process.isRunning {
            if Task.isCancelled || ContinuousClock.now >= deadline {
                process.terminate()
                process.waitUntilExit()
                try Task.checkCancellation()
                throw URLError(.timedOut)
            }
            Thread.sleep(forTimeInterval: 0.05)
        }
        guard process.terminationStatus == 0 else { throw CocoaError(.executableRuntimeMismatch) }
        let result = try JSONDecoder().decode(Output.self, from: Data(contentsOf: output.appendingPathExtension("json")))
        let text = result.transcription.map(\.text).joined()
        return CloudHearing.transcript(text, reported: result.result.language, hint: language, target: nil, seconds: seconds, meeting: meeting)
    }
}
