import SwiftUI

struct AlarmEditor: View {
    @Environment(AlarmStore.self) private var store
    @Environment(SoundLibrary.self) private var sounds
    @Environment(\.dismiss) private var dismiss
    @State var plan: AlarmPlan
    @State private var error: String?
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Alarm name", text: $plan.name)
                    DatePicker("Time", selection: $plan.date, displayedComponents: .hourAndMinute).datePickerStyle(.wheel).labelsHidden().frame(maxWidth: .infinity)
                }
                Section("When") {
                    Picker("Repeat", selection: $plan.rule) { ForEach(RepeatRule.allCases) { Text($0.title).tag($0) } }
                    if plan.rule != .shabbos {
                        DisclosureGroup {
                            DatePicker("Date", selection: $plan.date, in: Calendar.current.startOfDay(for: Date())..., displayedComponents: .date)
                                .datePickerStyle(.graphical).labelsHidden()
                        } label: {
                            HStack {
                                Text(plan.rule.days > 1 ? "Start date" : "Date")
                                Spacer()
                                Text(AlarmPlan.dateLabel(plan.date)).foregroundStyle(.secondary)
                            }
                        }
                    }
                    Text(plan.repeatDetail()).font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Picker("Alarm mode", selection: $plan.delivery) { ForEach(Delivery.allCases) { Text($0.title).tag($0) } }
                    Group {
                        Picker("Ring for", selection: $plan.duration) { ForEach(AlarmPlan.ringDurations, id: \.self) { Text($0 < 60 ? "\($0) seconds" : "\($0 / 60) minute\($0 == 60 ? "" : "s")").tag($0) } }
                    }
                } header: { Text("Ringing & shutoff") } footer: {
                    Text(plan.delivery == .system ? "Keep the ringer on, allow notification sounds, and turn off Focus or allow this app. Durations of 1–5 minutes play a sequence of 29-second sounds with brief gaps, then end automatically. iOS controls delivery and may delay or silence sounds; timing is approximate." : "Stops automatically after your chosen duration. Start bedside mode before Shabbos and keep the app open, phone unlocked, and plugged in. Leaving the app interrupts this mode. Uses media volume, including when the ringer is silent.")
                }
                Section("Alarm sound") {
                    NavigationLink {
                        AlarmSoundPicker(selection: $plan.sound)
                    } label: {
                        LabeledContent("Sound", value: sounds.title(plan.sound))
                    }
                    SoundPreviewControls(
                        id: "alarm-\(plan.sound)-\(plan.delivery.rawValue)-\(plan.duration)",
                        label: sounds.title(plan.sound),
                        sound: { try plan.delivery == .system ? sounds.notificationSound(plan) : plan.sound },
                        duration: { try plan.delivery == .system ? Double(plan.notificationSoundDuration) : sounds.duration(plan.sound) }
                    )
                    if plan.delivery == .system && plan.notificationDuration >= 60 {
                        Text("Preview plays one 29-second segment of the alarm.").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section { Text("Set and test your alarms before Shabbos or Yuntif. Check the phone’s volume before relying on it.").font(.footnote).foregroundStyle(.secondary) }
            }.listRowBackground(Palette.card).scrollContentBackground(.hidden).background(Palette.background)
                .navigationTitle("\(store.plans.contains(where: { $0.id == plan.id }) ? "Edit" : "New") alarm")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(store.busy) }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(store.busy ? "Saving…" : "Save") {
                            sounds.stop()
                            plan.name = plan.name.trimmingCharacters(in: .whitespacesAndNewlines)
                            if plan.name.isEmpty { plan.name = store.newPlan().name }
                            Task { if await store.save(plan) { dismiss() } else { error = store.error; store.error = nil } }
                        }.bold().disabled(store.busy)
                    }
                }.interactiveDismissDisabled(store.busy)
                .alert("Please check", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") { error = nil } } message: { Text(error ?? "") }
                .onAppear { plan.duration = plan.notificationDuration }
                .onChange(of: plan.sound) { _, _ in sounds.stop() }
                .onChange(of: plan.duration) { _, _ in sounds.stop() }
                .onChange(of: plan.delivery) { _, mode in
                    sounds.stop()
                    if mode == .system { plan.duration = plan.notificationDuration }
                }
                .onDisappear { sounds.stop() }
        }
    }
}

/// Only sound rows are buttons; section headings never participate in selection.
private struct AlarmSoundPicker: View {
    @Environment(SoundLibrary.self) private var sounds
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: String

    var body: some View {
        List {
            ForEach(sounds.groups) { group in
                Section {
                    if group.files.isEmpty {
                        Text("No uploaded sounds yet.").foregroundStyle(.secondary)
                    }
                    ForEach(group.files, id: \.self) { file in
                        Button {
                            selection = file
                            dismiss()
                        } label: {
                            HStack {
                                Text(sounds.title(file)).foregroundStyle(.primary)
                                Spacer()
                                if selection == file {
                                    Image(systemName: "checkmark").foregroundStyle(Palette.mint)
                                }
                            }.contentShape(Rectangle())
                        }
                        .buttonStyle(SoundRowButtonStyle())
                        .listRowInsets(EdgeInsets())
                        .accessibilityAddTraits(selection == file ? [.isSelected] : [])
                    }
                } header: { Text(group.title).textCase(nil) }
                .listRowBackground(Palette.card)
            }
        }
        .scrollContentBackground(.hidden).background(Palette.background)
        .navigationTitle("Sound")
    }
}

private struct SoundRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(Palette.card.overlay(Color.black.opacity(configuration.isPressed ? 0.08 : 0)))
            .contentShape(Rectangle())
    }
}
