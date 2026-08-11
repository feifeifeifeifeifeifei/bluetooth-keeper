import Foundation

/// Pure logic for the "quiet hours" window, expressed in minutes-of-day (0...1439).
public enum QuietHours {
    /// Returns whether `minuteOfDay` falls inside the half-open window `[start, end)`.
    ///
    /// - If `start < end` the window is within a single day.
    /// - If `start > end` the window wraps past midnight (e.g. 23:00 → 08:00).
    /// - If `start == end` the window is empty and this always returns `false`.
    public static func contains(minuteOfDay m: Int, start: Int, end: Int) -> Bool {
        guard start != end else { return false }
        if start < end { return m >= start && m < end }
        return m >= start || m < end
    }
}
