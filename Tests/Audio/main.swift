import Foundation
import AVFoundation
let root = URL(fileURLWithPath: CommandLine.arguments[1])
let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at: folder) }
for file in SoundNames.bundled {
    let name = (file as NSString).deletingPathExtension
    let source = try AVAudioFile(forReading: root.appendingPathComponent(file))
    let sourceBuffer = AVAudioPCMBuffer(pcmFormat: source.processingFormat, frameCapacity: AVAudioFrameCount(source.length))!
    try source.read(into: sourceBuffer)
    var sourceEnergy = 0.0
    var sourcePeak: Float = 0
    for channel in 0..<Int(source.processingFormat.channelCount) {
        for frame in 0..<Int(source.length) {
            let sample = sourceBuffer.floatChannelData![channel][frame]
            sourcePeak = max(sourcePeak, abs(sample))
            sourceEnergy += Double(sample) * Double(sample)
        }
    }
    assert(sourcePeak < 0.999, "Clipping in \(file)")
    if ["Electronic Beat.wav", "Rhythm.wav", "Cabinet.wav"].contains(file) {
        let rms = sqrt(sourceEnergy / Double(source.length) / Double(source.processingFormat.channelCount))
        assert(abs(20 * log10(rms) - (-12)) < 0.05, "Unexpected loudness in \(file)")
    }
    for seconds in [10,15,20,25,29] {
        let url = try NotificationAudio.render(source: root.appendingPathComponent("\(name).wav"), seconds: seconds, directory: folder)
        let audio = try AVAudioFile(forReading: url)
        assert(abs(Double(audio.length) / audio.processingFormat.sampleRate - Double(seconds)) < 0.001)
        assert(Double(audio.length) / audio.processingFormat.sampleRate < 30)
        let cached = try NotificationAudio.render(source: root.appendingPathComponent("\(name).wav"), seconds: seconds, directory: folder)
        assert(url == cached)
        let buffer = AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: AVAudioFrameCount(audio.length))!
        try audio.read(into: buffer)
        // Notification conversion must preserve the prepared sample levels.
        for channel in 0..<Int(audio.processingFormat.channelCount) {
            for frame in stride(from: 0, to: Int(audio.length), by: 997) {
                assert(abs(buffer.floatChannelData![channel][frame] - sourceBuffer.floatChannelData![channel][frame % Int(source.length)]) < 0.0001)
            }
        }
        let samples = buffer.floatChannelData![0]
        // Verify sound is still present near the end, not merely padded silence.
        let lastSecond = Int(audio.length) - Int(audio.processingFormat.sampleRate)
        assert((lastSecond..<Int(audio.length)).contains { abs(samples[$0]) > 0.01 })
    }
}
do {
    _ = try NotificationAudio.render(source: root.appendingPathComponent("Dawn.wav"), seconds: 30, directory: folder)
    fatalError("30-second notification must be rejected")
} catch NotificationAudio.Failure.invalidAudio {}
print("Passed: all \(SoundNames.bundled.count * 5) sound/duration combinations, no source clipping, new sound RMS levels, preserved notification levels, exact duration, audio at end, cache reuse, rejection of 30 seconds.")
