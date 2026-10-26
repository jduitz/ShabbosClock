import AVFoundation
import Observation
import SwiftUI
import UniformTypeIdentifiers

@MainActor @Observable
final class SoundLibrary {
    var imported: [String] = []
    private(set) var player: AVAudioPlayer?
    private(set) var playbackID: String?
    private var paused = false
    private var names = SoundNames()
    private var catalogError: Error?
    var all: [String] { SoundNames.bundled + imported }
    var groups: [SoundGroup] {
        [SoundGroup(title: "Loud Defaults", files: SoundNames.loudDefaults),
         SoundGroup(title: "Quiet Defaults", files: SoundNames.quietDefaults),
         SoundGroup(title: "Custom", files: imported)]
    }
    static var directory: URL {
        FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Sounds")
    }
    private var namesFile: URL { Self.directory.appendingPathComponent("sound-names.json") }
    init() {
        do {
            if FileManager.default.fileExists(atPath: namesFile.path) {
                names = try JSONDecoder().decode(SoundNames.self, from: Data(contentsOf: namesFile))
            }
        } catch { catalogError = error }
        refresh()
    }
    func refresh() {
        imported = ((try? FileManager.default.contentsOfDirectory(atPath: Self.directory.path)) ?? []).filter { $0.hasSuffix(".caf") && !$0.hasPrefix(NotificationAudio.prefix) && !$0.hasPrefix(".") }.sorted()
    }
    func title(_ name: String) -> String { names.title(name) }
    func rename(_ file: String, to title: String) throws {
        if let catalogError { throw catalogError }
        var updated = names
        try updated.rename(file, to: title, files: all)
        try JSONEncoder().encode(updated).write(to: namesFile, options: .atomic)
        names = updated
    }
    func delete(_ file: String, usedBy plans: [AlarmPlan]) throws {
        guard imported.contains(file), !SoundNames.bundled.contains(file) else {
            throw AppError.message("Only uploaded sounds can be deleted.")
        }
        guard !plans.contains(where: { $0.sound == file }) else {
            throw AppError.message("An alarm uses this sound. Choose a different sound for that alarm, or delete the alarm, before deleting this sound.")
        }
        if playbackID == file { stop() }
        try FileManager.default.removeItem(at: Self.directory.appendingPathComponent(file))
        refresh()
        // Old display-name entries are harmless: only existing audio files appear
        // in the library or reserve names. Prune them when the catalog is writable.
        if catalogError == nil {
            names.titles.removeValue(forKey: file)
            try? JSONEncoder().encode(names).write(to: namesFile, options: .atomic)
        }
    }
    func url(for name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: nil) ?? (FileManager.default.fileExists(atPath: Self.directory.appendingPathComponent(name).path) ? Self.directory.appendingPathComponent(name) : nil)
    }
    func duration(_ name: String) throws -> TimeInterval {
        guard let source = url(for: name) else { throw AppError.message("This sound is missing. Choose another sound.") }
        let audio = try AVAudioFile(forReading: source)
        return Double(audio.length) / audio.processingFormat.sampleRate
    }
    func notificationSound(_ plan: AlarmPlan) throws -> String {
        guard let source = url(for: plan.sound) else { throw AppError.message("This sound is missing. Choose another sound.") }
        return try NotificationAudio.render(source: source, seconds: plan.notificationSoundDuration, directory: Self.directory).lastPathComponent
    }
    func play(_ name: String, loop: Bool = false) throws {
        guard let url = url(for: name) else { throw AppError.message("This sound is missing. Please choose another sound.") }
        let next = try AVAudioPlayer(contentsOf: url)
        stop()
        try activateAudio()
        next.numberOfLoops = loop ? -1 : 0
        guard next.play() else { throw AppError.message("The sound could not play.") }
        player = next
        playbackID = name
        paused = false
    }
    private func activateAudio() throws {
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try AVAudioSession.sharedInstance().setActive(true)
    }
    func isPlaying(_ id: String) -> Bool { playbackID == id && player?.isPlaying == true }
    func elapsed(_ id: String) -> TimeInterval {
        guard playbackID == id, let player else { return 0 }
        // AVAudioPlayer resets currentTime after reaching the end of a clip.
        return !player.isPlaying && !paused ? player.duration : player.currentTime
    }
    func togglePreview(_ id: String, sound: () throws -> String) throws {
        if playbackID == id, let player {
            if player.isPlaying {
                player.pause()
                paused = true
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            } else {
                try activateAudio()
                if !paused { player.currentTime = 0 }
                guard player.play() else { throw AppError.message("The sound could not play.") }
                paused = false
            }
        } else {
            try play(sound())
            playbackID = id
        }
    }
    func restartPreview(_ id: String, sound: () throws -> String) throws {
        if playbackID == id, let player {
            player.pause()
            player.currentTime = 0
            paused = true
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } else {
            let name = try sound()
            guard let source = url(for: name) else { throw AppError.message("This sound is missing. Please choose another sound.") }
            let resetPlayer = try AVAudioPlayer(contentsOf: source)
            stop()
            player = resetPlayer
            playbackID = id
            paused = true
        }
    }
    func stop() {
        player?.stop()
        player = nil
        playbackID = nil
        paused = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    func importAudio(_ source: URL) throws {
        if let catalogError { throw catalogError }
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let title = names.uniqueTitle(source.deletingPathExtension().lastPathComponent, files: all)
        let file = "imported-\(UUID().uuidString).caf"
        let destination = Self.directory.appendingPathComponent(file)
        try ImportedAudio.copy(source: source, destination: destination)
        do {
            var updated = names
            updated.titles[file] = title
            try JSONEncoder().encode(updated).write(to: namesFile, options: .atomic)
            names = updated
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
        refresh()
    }
}

/// Both preview surfaces share the same transport and playback state.
struct SoundPreviewControls: View {
    @Environment(SoundLibrary.self) private var sounds
    let id: String
    let label: String
    let sound: () throws -> String
    let duration: () throws -> TimeInterval
    @State private var total: TimeInterval = 0
    @State private var error: String?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.2)) { _ in
            let playing = sounds.isPlaying(id)
            HStack(spacing: 8) {
                Text("\(sounds.elapsed(id), specifier: "%.1f")s / \(total, specifier: "%.1f")s")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    .accessibilityLabel("\(sounds.elapsed(id), specifier: "%.1f") seconds of \(total, specifier: "%.1f") seconds")
                Spacer(minLength: 0)
                Button {
                    do { try sounds.togglePreview(id, sound: sound) } catch { self.error = error.localizedDescription }
                } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill").frame(width: 44, height: 44)
                }.accessibilityLabel("\(playing ? "Pause" : "Play") \(label)")
                Button {
                    do { try sounds.restartPreview(id, sound: sound) } catch { self.error = error.localizedDescription }
                } label: {
                    Image(systemName: "arrow.counterclockwise").frame(width: 44, height: 44)
                }.accessibilityLabel("Restart \(label)")
            }.buttonStyle(.borderless)
        }
        .task(id: id) {
            do { total = try duration() } catch { total = 0; self.error = error.localizedDescription }
        }
        .alert("Could not preview sound", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }
}

struct SoundLibraryView: View {
    @Environment(SoundLibrary.self) private var sounds
    @Environment(AlarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var importing = false
    @State private var error: String?
    @State private var renaming: SoundToRename?
    @State private var deleting: String?
    private struct SoundToRename: Identifiable { let id: String }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { importing = true } label: {
                        Label("Import audio from Files", systemImage: "square.and.arrow.down")
                    }
                    Text("Choose MP3, M4A, WAV, or other supported audio. Longer clips are automatically trimmed to the first 29 seconds. Imported sounds are available in every alarm’s Sound menu.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.listRowBackground(Palette.card)
                ForEach(sounds.groups) { group in
                    Section {
                        if group.files.isEmpty {
                            Text("No uploaded sounds yet.").foregroundStyle(.secondary)
                        }
                        ForEach(group.files, id: \.self) { name in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Image(systemName: "waveform").foregroundStyle(Palette.red)
                                    Text(sounds.title(name))
                                    Spacer()
                                    if sounds.imported.contains(name) {
                                        Button { renaming = SoundToRename(id: name) } label: {
                                            Image(systemName: "pencil").frame(width: 44, height: 44)
                                        }.buttonStyle(.borderless).accessibilityLabel("Rename \(sounds.title(name))")
                                        Button(role: .destructive) { deleting = name } label: {
                                            Image(systemName: "trash").foregroundStyle(Palette.red).frame(width: 44, height: 44)
                                        }.buttonStyle(.borderless).accessibilityLabel("Delete \(sounds.title(name))")
                                    }
                                }
                                SoundPreviewControls(id: name, label: sounds.title(name), sound: { name }, duration: { try sounds.duration(name) })
                            }.padding(.vertical, 6)
                        }
                    } header: { Text(group.title).textCase(nil) }
                    .listRowBackground(Palette.card)
                }
                Section {
                    Text("Previews use media volume. Lock screen alarms use notification volume and require the ringer on.").font(.footnote).foregroundStyle(.secondary)
                }.listRowBackground(Palette.card)
                Section("Sound credits") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Electronic Beat: “Electronic Ringtone Alarm” by Alexander / Orange Free Sounds.")
                        Link("Original sound", destination: URL(string: "https://orangefreesounds.com/electronic-ringtone-alarm/")!)
                        Link("CC BY-NC 4.0 · Noncommercial use", destination: URL(string: "https://creativecommons.org/licenses/by-nc/4.0/")!)
                        Text("Converted to WAV, trimmed, faded at the boundaries, and adjusted for consistent loudness.")
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Rhythm and Cabinet by SoundReality / Jurij, via Pixabay. Converted to WAV and adjusted for consistent loudness, with boundary trims and fades.")
                        Link("Rhythm original", destination: URL(string: "https://pixabay.com/sound-effects/musical-phone-ringtone-rhythm-455516/")!)
                        Link("Cabinet original", destination: URL(string: "https://pixabay.com/sound-effects/film-special-effects-phone-ringtone-cabinet-356927/")!)
                        Link("Pixabay Content License", destination: URL(string: "https://pixabay.com/service/license-summary/")!)
                    }
                }.font(.footnote).listRowBackground(Palette.card)
            }
            .scrollContentBackground(.hidden).background(Palette.background)
            .navigationTitle("Sound library")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.audio]) { result in
                do { try sounds.importAudio(result.get()) } catch { self.error = error.localizedDescription }
            }
            .sheet(item: $renaming) { target in RenameSoundView(file: target.id, name: sounds.title(target.id)) }
            .confirmationDialog("Delete uploaded sound?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
                if let file = deleting {
                    Button("Delete \(sounds.title(file))", role: .destructive) {
                        do { try sounds.delete(file, usedBy: store.plans) }
                        catch { self.error = error.localizedDescription }
                        deleting = nil
                    }
                }
                Button("Cancel", role: .cancel) { deleting = nil }
            } message: {
                Text("This removes the uploaded copy from the app. Your original file is kept.")
            }
            .alert("Sound library needs attention", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
            .onDisappear { sounds.stop() }
        }
    }
}

private struct RenameSoundView: View {
    @Environment(SoundLibrary.self) private var sounds
    @Environment(\.dismiss) private var dismiss
    let file: String
    @State var name: String
    @State private var error: String?
    var body: some View {
        NavigationStack {
            Form {
                TextField("Sound name", text: $name)
                if let error { Text(error).foregroundStyle(Palette.red) }
            }
            .navigationTitle("Rename sound")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do { try sounds.rename(file, to: name); dismiss() }
                        catch { self.error = error.localizedDescription }
                    }
                }
            }
        }.presentationDetents([.medium])
    }
}
