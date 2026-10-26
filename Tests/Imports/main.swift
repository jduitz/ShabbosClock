import AVFoundation
import Foundation

let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }

for rate in [44100.0, 48000.0] {
    for seconds in [2.0, 29.0, 29.9, 30.0, 45.0] {
        let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2)!
        let count = AVAudioFrameCount(rate * seconds)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!
        buffer.frameLength = count
        for channel in 0..<2 {
            for frame in 0..<Int(count) {
                buffer.floatChannelData![channel][frame] = Float(sin(Double(frame) * 0.04 + Double(channel))) * 0.3
            }
        }
        let source = folder.appendingPathComponent("source-\(rate)-\(seconds).caf")
        do {
            let file = try AVAudioFile(forWriting: source, settings: format.settings)
            try file.write(from: buffer)
        }
        let destination = folder.appendingPathComponent("import-\(rate)-\(seconds).caf")
        try ImportedAudio.copy(source: source, destination: destination)
        let result = try AVAudioFile(forReading: destination)
        let expected = min(AVAudioFramePosition(count), AVAudioFramePosition(29 * rate))
        assert(result.length == expected)
        assert(Double(result.length) / result.processingFormat.sampleRate < 30)
        assert(result.processingFormat.channelCount == 2)
        let read = AVAudioPCMBuffer(pcmFormat: result.processingFormat, frameCapacity: AVAudioFrameCount(result.length))!
        try result.read(into: read)
        for channel in 0..<2 {
            for frame in [0, 100, Int(result.length) - 1] {
                assert(abs(read.floatChannelData![channel][frame] - buffer.floatChannelData![channel][frame]) < 0.00001)
            }
        }
        // Every imported clip is accepted by the notification renderer.
        _ = try NotificationAudio.render(source: destination, seconds: 29, directory: folder.appendingPathComponent("notifications"))
    }
}
let invalid = folder.appendingPathComponent("invalid.txt")
try Data("not audio".utf8).write(to: invalid)
let badDestination = folder.appendingPathComponent("bad.caf")
do {
    try ImportedAudio.copy(source: invalid, destination: badDestination)
    fatalError("Invalid audio must be rejected")
} catch {}
assert(!FileManager.default.fileExists(atPath: badDestination.path))
let remainingFiles = try FileManager.default.contentsOfDirectory(atPath: folder.path)
assert(!remainingFiles.contains { $0.hasPrefix(".") })
print("Passed: short clips preserved, long/exact-30-second clips trimmed to 29 seconds, stereo PCM preserved at 44.1/48 kHz, notification rendering, invalid input cleanup.")

var names = SoundNames()
var files = SoundNames.bundled
assert(names.uniqueTitle("Dawn", files: files) == "Dawn #2")
names.titles["first.caf"] = names.uniqueTitle("Dawn", files: files)
files.append("first.caf")
assert(names.uniqueTitle("Dawn", files: files) == "Dawn #3")
assert(names.uniqueTitle("  dawn  ", files: files) == "dawn #3")
assert(names.uniqueTitle("New song", files: files) == "New song")
assert(names.uniqueTitle(" \n ", files: files) == "Imported sound")
try names.rename("first.caf", to: "Morning song", files: files)
assert(names.title("first.caf") == "Morning song")
try names.rename("first.caf", to: "Morning song", files: files)
names.titles["second.caf"] = "Another song"
files.append("second.caf")
for duplicate in ["Morning song", "morning SONG", "  Morning   song ", "Mórning song"] + SoundNames.bundled.map({ names.title($0) }) {
    do {
        try names.rename("second.caf", to: duplicate, files: files)
        fatalError("Duplicate names must be rejected")
    } catch SoundNames.Failure.duplicateName {}
}
do {
    try names.rename("Dawn.wav", to: "New name", files: files)
    fatalError("Bundled sounds must not be renamed")
} catch SoundNames.Failure.builtIn {}
do {
    try names.rename("first.caf", to: "  ", files: files)
    fatalError("Empty names must be rejected")
} catch SoundNames.Failure.emptyName {}
let restored = try JSONDecoder().decode(SoundNames.self, from: JSONEncoder().encode(names))
assert(restored.title("first.caf") == "Morning song")
assert(restored.title("legacy-123456.caf") == "legacy-123456")
assert(files.contains("first.caf")) // Stable filename remains valid for existing alarms.
print("Passed: #2/#3 import names, built-in name reservation, case/whitespace/accent uniqueness, rename validation, stable file IDs, catalog round trip, legacy filename fallback.")
