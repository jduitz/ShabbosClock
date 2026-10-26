import SwiftUI

@main
struct ShabbosClockApp: App {
    @State private var store = AlarmStore()
    @State private var sounds = SoundLibrary()
    var body: some Scene {
        WindowGroup { HomeView().environment(store).environment(sounds).tint(Palette.mint).preferredColorScheme(.light) }
    }
}
enum Palette {
    static let background = Color.white
    static let card = Color(red: 0.94, green: 0.97, blue: 1.0)
    static let mint = Color(red: 0.10, green: 0.30, blue: 0.72)
    static let red = Color(red: 0.78, green: 0.12, blue: 0.20)
}
struct HomeView: View {
    @Environment(AlarmStore.self) private var store
    @State private var editing: AlarmPlan?
    @State private var bedside = false
    @State private var showSounds = false
    @State private var deleting: AlarmPlan?
    var body: some View {
        @Bindable var store = store
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack {
                        Label("SHABBOS CLOCK", systemImage: "sun.horizon.fill").font(.caption.weight(.bold)).tracking(2).foregroundStyle(Palette.mint)
                        Spacer()
                        Button { editing = store.newPlan() } label: { Image(systemName: "plus").font(.title2).padding(12).background(Palette.card, in: Circle()) }.accessibilityLabel("New alarm")
                    }
                    Text("Rest easy.\nWake gently.").foregroundStyle(Palette.mint).font(.system(size: 43, weight: .medium, design: .serif))
                    HStack(spacing: 12) {
                        Image(systemName: "bell.badge.waveform.fill").foregroundStyle(Palette.red)
                        Text("Use **Lock screen** mode for alarms to work with your screen locked--keep your ringer on. Use **Bedside** mode for alarms to work with your screen on.").font(.subheadline)
                    }.padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Palette.card, in: RoundedRectangle(cornerRadius: 20))
                    Button { showSounds = true } label: {
                        HStack {
                            Image(systemName: "music.note.list").foregroundStyle(Palette.red)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Sound library").font(.headline)
                                Text("Listen to sounds or import your own").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                        }.padding(18).background(Palette.card, in: RoundedRectangle(cornerRadius: 20))
                    }.buttonStyle(.plain)
                    HStack { Text("Your alarms").font(.title3.bold()); Spacer(); Text("\(store.plans.count)").foregroundStyle(.secondary) }
                    if store.plans.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "sun.horizon").font(.system(size: 44)).foregroundStyle(Palette.mint)
                            Button("Create your first alarm") { editing = store.newPlan() }.buttonStyle(.borderedProminent).foregroundStyle(Palette.background)
                        }.frame(maxWidth: .infinity).padding(.vertical, 32)
                    }
                    ForEach(store.plans) { plan in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(plan.date, format: .dateTime.hour().minute()).font(.system(size: 38, weight: .light, design: .rounded))
                                    Text(plan.name).font(.headline)
                                }.foregroundStyle(.primary)
                                Spacer()
                                Toggle("Enable \(plan.name)", isOn: Binding(get: { plan.enabled }, set: { value in var updated = plan; updated.enabled = value; Task { _ = await store.save(updated) } })).labelsHidden()
                            }
                            TimelineView(.periodic(from: .now, by: 60)) { context in
                                Text(plan.summary(after: context.date)).font(.subheadline).foregroundStyle(Palette.mint)
                            }
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(plan.durationLabel)
                                    Text(plan.delivery == .bedside ? "Bedside mode required" : "Lock screen · Ringer must be on")
                                }.font(.caption).foregroundStyle(.secondary)
                                Spacer()
                                Button { editing = plan } label: { Label("Edit", systemImage: "pencil").font(.headline).frame(minWidth: 60, minHeight: 32) }.buttonStyle(.bordered).controlSize(.large).accessibilityLabel("Edit \(plan.name)")
                                Button(role: .destructive) { deleting = plan } label: { Image(systemName: "trash").foregroundStyle(Palette.red).padding(8) }.accessibilityLabel("Delete \(plan.name)")
                            }
                            if plan.enabled && plan.occurrences(after: Date()).isEmpty { Text("Finished · ready to delete").font(.caption).foregroundStyle(.secondary) }
                        }.padding(20).background(Palette.card, in: RoundedRectangle(cornerRadius: 24))
                    }
                    if store.plans.contains(where: { $0.enabled && $0.delivery == .bedside }) {
                        Button { bedside = true } label: { Label("Start bedside mode", systemImage: "moon.zzz.fill").frame(maxWidth: .infinity).padding(10) }.buttonStyle(.borderedProminent).foregroundStyle(Palette.background)
                        Text("For timed shutoff, keep bedside mode open, your phone unlocked, and connected to power. Lock screen alarms work with the app closed but need the ringer on.").font(.footnote).foregroundStyle(.secondary)
                    }
                    Button { editing = store.newPlan() } label: { Label("New alarm", systemImage: "plus").frame(maxWidth: .infinity).padding(12) }.buttonStyle(.bordered)
                }.padding(24)
            }.background(Palette.background).toolbar(.hidden, for: .navigationBar)
                .disabled(store.busy)
                .sheet(item: $editing) { AlarmEditor(plan: $0) }
                .sheet(isPresented: $showSounds) { SoundLibraryView() }
                .fullScreenCover(isPresented: $bedside) { BedsideView() }
                .confirmationDialog("Delete this alarm and its scheduled repeats?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
                    Button("Delete alarm", role: .destructive) { if let deleting { store.delete(deleting) }; deleting = nil }
                }
                .alert("Alarm needs attention", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
                    Button("OK") { store.error = nil }
                    Button("Open Settings") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
                } message: { Text(store.error ?? "") }
        }
    }
}
