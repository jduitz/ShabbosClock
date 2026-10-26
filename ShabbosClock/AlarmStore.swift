import Foundation
import Observation

@MainActor @Observable
final class AlarmStore {
    var plans: [AlarmPlan] = []
    var error: String?
    var busy = false
    private let service = AlarmService()
    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("alarms.json")
    init() {
        do {
            if FileManager.default.fileExists(atPath: file.path) { plans = try JSONDecoder().decode([AlarmPlan].self, from: Data(contentsOf: file)) }
        } catch { self.error = "Could not load saved alarms: \(error.localizedDescription)" }
    }
    func newPlan() -> AlarmPlan {
        AlarmPlan()
    }
    private func persist() throws { try JSONEncoder().encode(plans).write(to: file, options: .atomic) }
    func save(_ proposed: AlarmPlan) async -> Bool {
        var proposed = proposed
        proposed.name = proposed.name.trimmingCharacters(in: .whitespacesAndNewlines)
        proposed.duration = proposed.notificationDuration
        guard !busy else { return false }
        busy = true
        defer { busy = false }
        do {
            guard !proposed.name.isEmpty else { throw AppError.message("Give this alarm a name.") }
            if proposed.enabled && proposed.occurrences(after: Date()).isEmpty { throw AppError.message("Choose a future date and time.") }
            // Prepare audio before cancelling an existing reminder, so an import
            // failure does not destroy the previously scheduled alarm.
            let soundName = proposed.enabled && proposed.delivery == .system
                ? try SoundLibrary().notificationSound(proposed) : proposed.sound
            if proposed.enabled && proposed.delivery == .system {
                try await service.checkCapacity(proposed, replacing: plans.first(where: { $0.id == proposed.id })?.systemIDs ?? [])
            }
            if let old = plans.first(where: { $0.id == proposed.id }) { try service.cancel(old.systemIDs) }
            var plan = proposed
            plan.systemIDs = []
            plan.enabled = false
            if let index = plans.firstIndex(where: { $0.id == plan.id }) { plans[index] = plan } else { plans.append(plan) }
            try persist()
            if proposed.enabled && proposed.delivery == .system {
                try await service.schedule(proposed, soundName: soundName) { id in
                    guard let index = self.plans.firstIndex(where: { $0.id == plan.id }) else { return }
                    self.plans[index].systemIDs.append(id)
                    try self.persist()
                }
            }
            let index = plans.firstIndex(where: { $0.id == plan.id })!
            plans[index].enabled = proposed.enabled
            try persist()
            return true
        } catch {
            // Retain all journaled IDs even if cleanup fails, so Delete can retry.
            if let plan = plans.first(where: { $0.id == proposed.id }), !plan.enabled { try? service.cancel(plan.systemIDs) }
            self.error = error.localizedDescription
            return false
        }
    }
    func delete(_ plan: AlarmPlan) {
        guard !busy else { return }
        do {
            try service.cancel(plan.systemIDs)
            let remaining = plans.filter { $0.id != plan.id }
            try JSONEncoder().encode(remaining).write(to: file, options: .atomic)
            plans = remaining
        } catch { self.error = error.localizedDescription }
    }
}
