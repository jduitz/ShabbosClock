import SwiftUI
import AVFoundation
import Combine

struct BedsideView: View {
    @Environment(AlarmStore.self) private var store
    @Environment(SoundLibrary.self) private var sounds
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var events: [Event] = []
    @State private var end: Date?
    @State private var warning: String?
    @State private var brightness = Double(UIScreen.main.brightness)
    @State private var previousBrightness: CGFloat?
    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
    struct Event { let plan: AlarmPlan; let date: Date }
    private let nightBackground = Color(red: 0.91, green: 0.84, blue: 0.72)
    private let nightText = Color(red: 0.23, green: 0.25, blue: 0.28)
    private let nightSecondary = Color(red: 0.36, green: 0.38, blue: 0.41)
    private let nightAccent = Color(red: 0.25, green: 0.34, blue: 0.46)
    var body: some View {
        VStack(spacing: 24) {
            HStack { Spacer(); Button("Exit") { dismiss() }.foregroundStyle(nightAccent).padding() }
            Spacer()
            Image(systemName: "moon.stars").font(.system(size: 46)).foregroundStyle(nightAccent)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(context.date, format: .dateTime.hour().minute()).font(.system(size: 72, weight: .ultraLight, design: .rounded)).minimumScaleFactor(0.5)
            }
            if end != nil { Text("Good morning.").font(.largeTitle).fontDesign(.serif) }
            if let next = events.first { Text("Next · \(next.date.formatted(date: .abbreviated, time: .shortened))").foregroundStyle(nightText) }
            if let warning { Text(warning).foregroundStyle(nightText).multilineTextAlignment(.center) }
            Spacer()
            VStack(spacing: 8) {
                HStack {
                    Text("Brightness")
                    Spacer()
                    Text("\(Int((brightness * 100).rounded()))%")
                        .monospacedDigit()
                }.font(.caption)
                HStack(spacing: 12) {
                    Image(systemName: "sun.min")
                    Slider(value: $brightness, in: 0...1, step: 0.01)
                        .accessibilityLabel("Bedside brightness")
                        .accessibilityValue("\(Int((brightness * 100).rounded())) percent")
                    Image(systemName: "sun.max.fill")
                }
            }
            Text("BEDSIDE MODE").font(.caption).tracking(3).foregroundStyle(nightText)
            Text("Keep this screen open and your phone connected to power.\nTimed alarms use media volume.").font(.footnote).multilineTextAlignment(.center).foregroundStyle(nightSecondary)
        }.padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(nightText)
            .tint(nightAccent)
            .background(nightBackground.ignoresSafeArea())
            .preferredColorScheme(.light)
            .onAppear {
                brightness = Double(UIScreen.main.brightness)
                if phase == .active { applyBedsideBrightness() }
                UIApplication.shared.isIdleTimerDisabled = true
                loadEvents()
            }
            .onDisappear {
                restoreBrightness()
                UIApplication.shared.isIdleTimerDisabled = false
                sounds.stop()
            }
            .onChange(of: brightness) { _, _ in
                if phase == .active { applyBedsideBrightness() }
            }
            .onChange(of: phase) { _, value in
                if value == .active {
                    applyBedsideBrightness()
                } else {
                    restoreBrightness()
                    sounds.stop(); end = nil; warning = "Bedside mode was interrupted. Any alarms missed while away will not ring."
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { _ in
                sounds.stop(); end = nil; warning = "Audio was interrupted. Check your volume and test playback before relying on bedside mode."
            }
            .onReceive(timer) { now in
                guard phase == .active else { return }
                if let end, now >= end { sounds.stop(); self.end = nil }
                while let event = events.first, event.date <= now {
                    events.removeFirst()
                    if event.plan.rule == .shabbos, let next = event.plan.occurrences(after: now).first { events.append(Event(plan: event.plan, date: next)); events.sort { $0.date < $1.date } }
                    guard now.timeIntervalSince(event.date) < 2 else { continue }
                    do { try sounds.play(event.plan.sound, loop: true); end = max(end ?? now, now.addingTimeInterval(Double(event.plan.duration))) }
                    catch { warning = error.localizedDescription }
                }
            }
    }
    private func applyBedsideBrightness() {
        if previousBrightness == nil { previousBrightness = UIScreen.main.brightness }
        UIScreen.main.brightness = CGFloat(brightness)
    }
    private func restoreBrightness() {
        guard let previousBrightness else { return }
        UIScreen.main.brightness = previousBrightness
        self.previousBrightness = nil
    }
    private func loadEvents() {
        events = store.plans.filter { $0.enabled && $0.delivery == .bedside }.flatMap { plan in plan.occurrences(after: Date()).map { Event(plan: plan, date: $0) } }.sorted { $0.date < $1.date }
    }
}
