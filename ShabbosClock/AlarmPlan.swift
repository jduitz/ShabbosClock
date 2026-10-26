import Foundation

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case once = "Just once", shabbos = "Every Shabbos", twoDays = "2 days · Yuntif", threeDays = "3 days · Yuntif"
    // Keep stored raw values compatible with existing saved alarms.
    var title: String {
        switch self {
        case .twoDays: return "2 Days · Yuntif"
        case .threeDays: return "3 Days · Yuntif"
        default: return rawValue
        }
    }
    var id: String { rawValue }
    var days: Int { self == .twoDays ? 2 : self == .threeDays ? 3 : 1 }
}
enum Delivery: String, Codable, CaseIterable, Identifiable {
    // Preserve the saved raw value from the earlier prototype.
    case system = "System alarm", bedside = "Timed bedside"
    var title: String { self == .system ? "Lock screen" : "Bedside" }
    var id: String { rawValue }
}
struct AlarmPlan: Codable, Identifiable, Equatable {
    var id = UUID()
    var name = "Alarm"
    var date = Date()
    var rule: RepeatRule = .once
    var delivery: Delivery = .system
    var duration = 29
    var sound = "Rhythm.wav"
    var enabled = true
    var systemIDs: [UUID] = []

    func occurrences(after now: Date, calendar: Calendar = .current) -> [Date] {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        if rule == .shabbos {
            var match = time
            match.weekday = 7
            return calendar.nextDate(after: now, matching: match, matchingPolicy: .nextTime, repeatedTimePolicy: .first).map { [$0] } ?? []
        }
        let start = calendar.startOfDay(for: date)
        return (0..<rule.days).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: start),
                  let fire = calendar.date(bySettingHour: time.hour!, minute: time.minute!, second: 0, of: day) else { return nil }
            return fire > now ? fire : nil
        }
    }
    func endDate(calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: rule.days - 1, to: date) ?? date
    }
    func repeatDetail(after now: Date = Date(), calendar: Calendar = .current) -> String {
        if rule == .shabbos {
            guard let first = occurrences(after: now, calendar: calendar).first else { return "Every Shabbos at the selected time." }
            return "First alarm: \(Self.dateLabel(first, calendar: calendar)) · At the selected time."
        }
        if rule.days > 1 { return "Ends \(Self.dateLabel(endDate(calendar: calendar), calendar: calendar)) · Same time each day." }
        return "Alarm: \(Self.dateLabel(date, calendar: calendar)) · Choose a future date and time."
    }
    static func dateLabel(_ date: Date, calendar: Calendar = .current) -> String {
        var format = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()
        format.calendar = calendar
        format.timeZone = calendar.timeZone
        return format.format(date)
    }
    static let ringDurations = [15, 29, 60, 120, 180, 240, 300]
    var notificationDuration: Int {
        Self.ringDurations.min { abs($0 - duration) < abs($1 - duration) } ?? 29
    }
    var notificationSoundDuration: Int { min(notificationDuration, 29) }
    var notificationOffsets: [Int] {
        notificationDuration < 60 ? [0] : Array(stride(from: 0, to: notificationDuration, by: 30))
    }
    var durationLabel: String {
        let seconds = delivery == .system ? notificationDuration : duration
        return seconds >= 60 && seconds % 60 == 0 ? "\(seconds / 60)min" : "\(seconds)s"
    }
    func summary(after now: Date = Date(), calendar: Calendar = .current) -> String {
        if rule == .shabbos {
            guard let next = occurrences(after: now, calendar: calendar).first else { return "Every Shabbos" }
            return "Every Shabbos · Next: \(Self.dateLabel(next, calendar: calendar))"
        }
        let start = "\(Self.dateLabel(date, calendar: calendar)) · \(rule.title)"
        if rule.days > 1 { return "\(start)\nLast day: \(Self.dateLabel(endDate(calendar: calendar), calendar: calendar))" }
        return start
    }
}

struct ReminderSchedule {
    let components: DateComponents
    let repeats: Bool
}

extension AlarmPlan {
    func reminderSchedules(after now: Date, calendar: Calendar = .current) -> [ReminderSchedule] {
        return occurrences(after: now, calendar: calendar).flatMap { start in
            notificationOffsets.compactMap { offset in
                guard let fire = calendar.date(byAdding: .second, value: offset, to: start) else { return nil }
                let fields: Set<Calendar.Component> = rule == .shabbos
                    ? [.weekday, .hour, .minute, .second]
                    : [.year, .month, .day, .hour, .minute, .second]
                var parts = calendar.dateComponents(fields, from: fire)
                parts.calendar = calendar
                if rule != .shabbos { parts.timeZone = calendar.timeZone }
                return ReminderSchedule(components: parts, repeats: rule == .shabbos)
            }
        }
    }
}
