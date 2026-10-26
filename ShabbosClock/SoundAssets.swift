import AVFoundation

/// Display names are separate from filenames so renaming never breaks saved alarms.
struct SoundNames: Codable {
    static let loudDefaults = ["Rhythm.wav", "Cabinet.wav", "Electronic Beat.wav"]
    static let quietDefaults = ["Dawn.wav", "Gentle.wav", "Chimes.wav"]
    static let bundled = loudDefaults + quietDefaults
    var titles: [String: String] = [:]

    func title(_ file: String) -> String {
        titles[file] ?? (file as NSString).deletingPathExtension
    }
    static func cleaned(_ title: String) -> String {
        title.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
    static func key(_ title: String) -> String {
        cleaned(title).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
    }
    func uniqueTitle(_ requested: String, files: [String]) -> String {
        let base = Self.cleaned(requested).isEmpty ? "Imported sound" : Self.cleaned(requested)
        let used = Set(files.map { Self.key(title($0)) })
        var candidate = base
        var suffix = 2
        while used.contains(Self.key(candidate)) {
            candidate = "\(base) #\(suffix)"
            suffix += 1
        }
        return candidate
    }
    mutating func rename(_ file: String, to requested: String, files: [String]) throws {
        guard !Self.bundled.contains(file), files.contains(file) else {
            throw Failure.builtIn
        }
        let name = Self.cleaned(requested)
        guard !name.isEmpty else { throw Failure.emptyName }
        guard !files.contains(where: { $0 != file && Self.key(title($0)) == Self.key(name) }) else {
            throw Failure.duplicateName
        }
        titles[file] = name
    }
    enum Failure: LocalizedError {
        case builtIn, emptyName, duplicateName
        var errorDescription: String? {
            switch self {
            case .builtIn: return "Only imported sounds can be renamed."
            case .emptyName: return "Enter a name for this sound."
            case .duplicateName: return "A sound already has that name. Choose a different name."
            }
        }
    }
}

struct SoundGroup: Identifiable {
    let title: String
    let files: [String]
    var id: String { title }
}

enum ImportedAudio {
    /// Decode only the first 29 seconds, with bounded memory even for large files.
    static func copy(source: URL, destination: URL) throws {
        let input = try AVAudioFile(forReading: source)
        let format = input.processingFormat
        guard format.sampleRate > 0, input.length > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8192) else {
            throw Failure.invalidAudio
        }
        try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        let temporary = destination.deletingLastPathComponent().appendingPathComponent(".\(UUID().uuidString).caf")
        do {
            do {
                let output = try AVAudioFile(forWriting: temporary, settings: format.settings)
                var remaining = min(input.length, AVAudioFramePosition((29 * format.sampleRate).rounded(.down)))
                while remaining > 0 {
                    try input.read(into: buffer, frameCount: AVAudioFrameCount(min(8192, remaining)))
                    guard buffer.frameLength > 0 else { throw Failure.invalidAudio }
                    try output.write(from: buffer)
                    remaining -= AVAudioFramePosition(buffer.frameLength)
                }
            }
            try FileManager.default.moveItem(at: temporary, to: destination)
        } catch {
            try? FileManager.default.removeItem(at: temporary)
            throw error
        }
    }
    enum Failure: LocalizedError {
        case invalidAudio
        var errorDescription: String? { "Choose a valid, nonempty audio file." }
    }
}
