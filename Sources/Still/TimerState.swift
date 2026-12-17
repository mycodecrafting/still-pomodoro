import Foundation

// simplify: Sessions live for this launch; persist a snapshot here if relaunch recovery is needed.
struct TimerState: Equatable {
    enum Phase: String {
        case focus, shortBreak, longBreak
        var title: String {
            switch self {
            case .focus: return "Focus"
            case .shortBreak: return "Short break"
            case .longBreak: return "Long break"
            }
        }
    }
    var phase: Phase = .focus
    var focusMinutes = 25
    var breakMinutes = 5
    var longBreakMinutes = 15
    /// Focus sessions before a long break.
    var cycles = 4
    var autoStartBreaks = false
    var autoStartFocus = false
    private(set) var completed = 0
    private(set) var remaining: TimeInterval = 25 * 60
    private(set) var deadline: Date?
    var isRunning: Bool { deadline != nil }
    var duration: TimeInterval {
        TimeInterval(phase == .focus ? focusMinutes : phase == .shortBreak ? breakMinutes : longBreakMinutes) * 60
    }
    var progress: Double { min(1, max(0, 1 - remaining / duration)) }
    var display: String {
        let seconds = max(0, Int(ceil(remaining)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
    mutating func toggle(now: Date = Date()) {
        if let deadline {
            remaining = max(0, deadline.timeIntervalSince(now))
            self.deadline = nil
        } else {
            deadline = now.addingTimeInterval(remaining)
        }
    }
    @discardableResult mutating func tick(now: Date = Date()) -> Bool {
        guard let deadline else { return false }
        remaining = max(0, deadline.timeIntervalSince(now))
        guard remaining == 0 else { return false }
        advance(completedSession: true)
        if phase == .focus ? autoStartFocus : autoStartBreaks { self.deadline = now.addingTimeInterval(remaining) }
        return true
    }
    mutating func reset() {
        deadline = nil
        remaining = duration
    }
    mutating func advance(completedSession: Bool = false) {
        if phase == .focus {
            if completedSession { completed += 1 }
            phase = completedSession && completed % cycles == 0 ? .longBreak : .shortBreak
        } else {
            phase = .focus
        }
        reset()
    }
}
