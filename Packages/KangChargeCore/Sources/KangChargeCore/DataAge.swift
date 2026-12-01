import Foundation

/// "How old is this reading?" labels for surfaces that can't refresh in real time
/// (widgets, Live Activities), so a frozen number is never mistaken for a live one.
public enum KCDataAge {
    /// Below this age a reading counts as fresh ("Just now").
    public static let freshInterval: TimeInterval = 60

    /// Localized age of a reading taken at `date`, as seen at `now`:
    /// "Just now", "3 min ago", "2 hr ago", "Yesterday"…
    public static func label(since date: Date, now: Date = .now) -> String {
        let age = now.timeIntervalSince(date)
        if age < freshInterval {
            return String(localized: "Just now", bundle: .module)
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        formatter.dateTimeStyle = .named
        // Floor to whole minutes so "1 min ago" isn't shown before a full minute has passed.
        let floored = date.addingTimeInterval(age.truncatingRemainder(dividingBy: 60))
        return formatter.localizedString(for: floored, relativeTo: now)
    }

    /// Timeline dates for a widget: one entry per minute from `start` up to `end`, so the
    /// age label keeps counting between reloads without spending the widget's refresh budget.
    public static func minuteSteps(from start: Date, until end: Date) -> [Date] {
        var dates = [start]
        var next = start.addingTimeInterval(60)
        while next < end, dates.count < 60 {
            dates.append(next)
            next = next.addingTimeInterval(60)
        }
        return dates
    }
}
