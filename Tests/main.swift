import Foundation
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "America/New_York")!
func date(_ value: String) -> Date { ISO8601DateFormatter().date(from: value)! }
var plan = AlarmPlan()
plan.date = date("2026-10-16T11:30:00Z")
plan.rule = .shabbos
let weekly = plan.occurrences(after: date("2026-10-16T15:00:00Z"), calendar: calendar)
assert(weekly == [date("2026-10-17T11:30:00Z")])
assert(plan.occurrences(after: weekly[0], calendar: calendar) == [date("2026-10-24T11:30:00Z")])
plan.rule = .threeDays
plan.date = date("2026-10-31T11:30:00Z")
let dates = plan.occurrences(after: date("2026-10-30T11:00:00Z"), calendar: calendar)
assert(dates.count == 3)
assert(dates[1].timeIntervalSince(dates[0]) == 25 * 3600)
assert(dates.allSatisfy { calendar.component(.hour, from: $0) == 7 })
assert(plan.occurrences(after: dates[1], calendar: calendar) == [dates[2]])
plan.rule = .once
assert(plan.occurrences(after: dates[2], calendar: calendar).isEmpty)
plan.rule = .twoDays
assert(plan.occurrences(after: date("2026-10-30T11:00:00Z"), calendar: calendar).count == 2)
let data = try JSONEncoder().encode(plan)
let decoded = try JSONDecoder().decode(AlarmPlan.self, from: data)
assert(decoded == plan)
print("Passed: weekly Saturday recurrence, next week, three-day Yuntif, DST wall time, elapsed dates, two-day Yuntif, persistence round trip.")
assert(AlarmPlan().delivery == .system)
assert(AlarmPlan().duration == 29 && AlarmPlan().notificationDuration == 29)
assert(AlarmPlan().sound == "Rhythm.wav")
assert(Delivery.system.title == "Lock screen")
// Preserve saved plans from the first prototype while changing the visible name.
let legacyDelivery = try JSONDecoder().decode(Delivery.self, from: Data("\"System alarm\"".utf8))
assert(legacyDelivery == .system)
plan.rule = .shabbos
let weeklyReminder = plan.reminderSchedules(after: date("2026-10-30T11:00:00Z"), calendar: calendar)
assert(weeklyReminder.count == 1 && weeklyReminder[0].repeats)
assert(weeklyReminder[0].components.weekday == 7)
assert(weeklyReminder[0].components.hour == 7 && weeklyReminder[0].components.minute == 30)
assert(weeklyReminder[0].components.year == nil && weeklyReminder[0].components.day == nil)
plan.rule = .threeDays
let reminders = plan.reminderSchedules(after: date("2026-10-30T11:00:00Z"), calendar: calendar)
assert(reminders.count == 3 && reminders.allSatisfy { !$0.repeats })
assert(reminders.compactMap { calendar.date(from: $0.components) } == dates)
assert(plan.reminderSchedules(after: dates[2], calendar: calendar).isEmpty)
print("Passed: iOS 18 lock screen default, saved delivery compatibility, weekly notification components, Yuntif notification dates across DST, no past reminders.")
plan.duration = 30
assert(plan.notificationDuration == 29)
plan.duration = 300
assert(plan.notificationDuration == 300)
assert(AlarmPlan.ringDurations == [15, 29, 60, 120, 180, 240, 300])
for duration in AlarmPlan.ringDurations {
    plan.duration = duration
    assert(plan.notificationDuration == duration)
    assert(plan.notificationSoundDuration == min(29, duration))
}
plan.duration = 29
print("Passed: notification duration choices and legacy duration normalization.")

assert(abs(AlarmPlan().date.timeIntervalSinceNow) < 2)
assert(Delivery.bedside.title == "Bedside")
assert(AlarmPlan().name == "Alarm")
plan.rule = .threeDays
plan.date = date("2026-10-31T11:30:00Z")
assert(plan.endDate(calendar: calendar) == date("2026-11-02T12:30:00Z"))
plan.rule = .twoDays
assert(plan.endDate(calendar: calendar) == date("2026-11-01T12:30:00Z"))
plan.rule = .shabbos
assert(plan.occurrences(after: date("2026-10-31T12:00:00Z"), calendar: calendar).first == date("2026-11-07T12:30:00Z"))
print("Passed: current-time default, labels, default alarm name, DST end dates, next Shabbos.")

var summaryFormat = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()
summaryFormat.calendar = calendar
summaryFormat.timeZone = calendar.timeZone
plan.rule = .shabbos
plan.date = date("2026-10-31T11:30:00Z")
assert(plan.summary(after: date("2026-10-30T12:00:00Z"), calendar: calendar) == "Every Shabbos · Next: \(summaryFormat.format(date("2026-10-31T11:30:00Z")))")
assert(plan.summary(after: date("2026-10-31T11:30:00Z"), calendar: calendar) == "Every Shabbos · Next: \(summaryFormat.format(date("2026-11-07T12:30:00Z")))")
for (rule, lastDay) in [(RepeatRule.twoDays, "2026-11-01T12:30:00Z"), (.threeDays, "2026-11-02T12:30:00Z")] {
    plan.rule = rule
    let summary = plan.summary(after: date("2026-10-30T12:00:00Z"), calendar: calendar)
    assert(summary.contains(rule.title))
    assert(summary.components(separatedBy: "\n").count == 2)
    assert(summary.hasSuffix("Last day: \(summaryFormat.format(date(lastDay)))"))
}
plan.rule = .once
assert(!plan.summary(calendar: calendar).contains("Last day:"))
print("Passed: Shabbos next-date summary rolls forward at alarm time, two-/three-day Yuntif inclusive last-day summaries across DST, one-off summary.")

// Every allowed duration expands into a finite sequence with no request at or
// after its stop time. Weekly requests all repeat, including minute/day rollover.
for duration in AlarmPlan.ringDurations {
    plan.duration = duration
    plan.rule = .once
    plan.date = date("2026-10-31T11:30:00Z")
    let schedules = plan.reminderSchedules(after: date("2026-10-30T12:00:00Z"), calendar: calendar)
    let expectedCount = duration < 60 ? 1 : duration / 30
    assert(schedules.count == expectedCount)
    for (index, schedule) in schedules.enumerated() {
        assert(!schedule.repeats)
        let fire = calendar.date(from: schedule.components)!
        assert(fire.timeIntervalSince(plan.date) == Double(index * 30))
        assert(fire.addingTimeInterval(Double(plan.notificationSoundDuration)) <= plan.date.addingTimeInterval(Double(duration)))
    }
}
plan.duration = 300
plan.rule = .shabbos
plan.date = date("2026-11-01T03:58:00Z") // Saturday 23:58, crosses into Sunday.
let rollover = plan.reminderSchedules(after: date("2026-10-30T12:00:00Z"), calendar: calendar)
assert(rollover.count == 10 && rollover.allSatisfy(\.repeats))
for (index, request) in rollover.enumerated() {
    let expected = plan.date.addingTimeInterval(Double(index * 30))
    let actual = calendar.nextDate(after: date("2026-10-30T12:00:00Z"), matching: request.components, matchingPolicy: .nextTime)!
    assert(actual == expected)
    assert(request.components.year == nil && request.components.day == nil)
}
plan.rule = .threeDays
plan.date = date("2026-10-31T11:30:00Z")
let longYuntif = plan.reminderSchedules(after: date("2026-10-30T12:00:00Z"), calendar: calendar)
assert(longYuntif.count == 30)
for (day, start) in dates.enumerated() {
    for segment in 0..<10 {
        let request = longYuntif[day * 10 + segment]
        assert(!request.repeats)
        assert(calendar.date(from: request.components) == start.addingTimeInterval(Double(segment * 30)))
    }
}
assert(plan.reminderSchedules(after: dates[1], calendar: calendar).count == 10)
assert(plan.reminderSchedules(after: dates[2], calendar: calendar).isEmpty)
let longRoundTrip = try JSONDecoder().decode(AlarmPlan.self, from: JSONEncoder().encode(plan))
assert(longRoundTrip.duration == 300 && longRoundTrip == plan)
print("Passed: exact shared duration menu, bounded notification segments, weekly midnight rollover, 30-request Yuntif sequence across DST, elapsed occurrence filtering, long-duration persistence.")
