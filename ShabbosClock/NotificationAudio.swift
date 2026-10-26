import AVFoundation
import CryptoKit

/// Materialize a finite PCM sound so iOS owns playback and stopping while locked.
/// Cached names include the source bytes and duration; pending reminders never
/// reference a file that is overwritten by a later edit or preview.
enum NotificationAudio {
    static let prefix = "timed-v1-"
    enum Failure: LocalizedError {
        case invalidAudio
        var errorDescription: String? { "Choose a valid audio clip shorter than 30 seconds and a duration from 10 to 29 seconds." }
    }
    static func render(source: URL, seconds: Int, directory: URL) throws -> URL {
        guard [10, 15, 20, 25, 29].contains(seconds) else { throw Failure.invalidAudio }
        let digest = SHA256.hash(data: try Data(contentsOf: source)).map { String(format: "%02x", $0) }.joined()
        let destination = directory.appendingPathComponent("\(prefix)\(digest)-\(seconds).caf")
        if FileManager.default.fileExists(atPath: destination.path) { return destination }
        let input = try AVAudioFile(forReading: source)
        let format = input.processingFormat
        guard input.length > 0, format.sampleRate > 0,
              Double(input.length) / format.sampleRate < 30,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8192) else { throw Failure.invalidAudio }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let temporary = directory.appendingPathComponent(".\(UUID().uuidString).caf")
        do {
            // Linear PCM is a supported notification format. Conversion also
            // makes imported clips independent of their original codec.
            let settings: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: format.sampleRate, AVNumberOfChannelsKey: format.channelCount,
                AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false]
            do {
                let output = try AVAudioFile(forWriting: temporary, settings: settings,
                                             commonFormat: format.commonFormat, interleaved: format.isInterleaved)
                var remaining = AVAudioFramePosition((Double(seconds) * format.sampleRate).rounded())
                while remaining > 0 {
                    if input.framePosition == input.length { input.framePosition = 0 }
                    let count = AVAudioFrameCount(min(8192, remaining, input.length - input.framePosition))
                    try input.read(into: buffer, frameCount: count)
                    guard buffer.frameLength > 0 else { throw Failure.invalidAudio }
                    try output.write(from: buffer)
                    remaining -= AVAudioFramePosition(buffer.frameLength)
                }
            } // Close the file before publishing it.
            try FileManager.default.moveItem(at: temporary, to: destination)
            return destination
        } catch {
            try? FileManager.default.removeItem(at: temporary)
            throw error
        }
    }
}
