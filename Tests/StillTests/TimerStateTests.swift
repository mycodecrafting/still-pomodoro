import XCTest

@testable import Still

final class TimerStateTests: XCTestCase {
    func testTimerLifecycle() {
        var timer = TimerState()
        let start = Date(timeIntervalSince1970: 1000)
        timer.toggle(now: start)
        XCTAssertFalse(timer.tick(now: start.addingTimeInterval(60)))
        XCTAssertEqual(timer.display, "24:00")
        timer.toggle(now: start.addingTimeInterval(90))
        XCTAssertEqual(timer.remaining, 1410)
        XCTAssertFalse(timer.tick(now: start.addingTimeInterval(500)))
        timer.toggle(now: start.addingTimeInterval(600))
        XCTAssertTrue(timer.tick(now: start.addingTimeInterval(3000)))  // Waking from sleep completes once.
        XCTAssertEqual(timer.completed, 1)
        XCTAssertEqual(timer.phase, .shortBreak)
        XCTAssertFalse(timer.isRunning)
        XCTAssertEqual(timer.display, "05:00")
        XCTAssertFalse(timer.tick(now: start.addingTimeInterval(4000)))
        for _ in 0..<3 {
            timer.advance()
            timer.toggle(now: start)
            XCTAssertTrue(timer.tick(now: start.addingTimeInterval(1500)))
        }
        XCTAssertEqual(timer.completed, 4)
        XCTAssertEqual(timer.phase, .longBreak)
        XCTAssertEqual(timer.display, "15:00")
        timer.advance()
        timer.advance()  // Skips do not earn a completed focus session.
        XCTAssertEqual(timer.completed, 4)
        timer.focusMinutes = 45
        timer.advance()
        XCTAssertEqual(timer.display, "45:00")
        timer.toggle(now: start)
        timer.reset()
        XCTAssertFalse(timer.isRunning)
        XCTAssertEqual(timer.progress, 0)
    }

    func testAutoStartAndCycles() {
        var timer = TimerState()
        timer.cycles = 2
        timer.autoStartBreaks = true
        let start = Date(timeIntervalSince1970: 0)
        timer.toggle(now: start)
        XCTAssertTrue(timer.tick(now: start.addingTimeInterval(1500)))
        XCTAssertEqual(timer.phase, .shortBreak)
        XCTAssertTrue(timer.isRunning)  // The break began on its own.
        XCTAssertEqual(timer.display, "05:00")
        XCTAssertTrue(timer.tick(now: start.addingTimeInterval(1800)))
        XCTAssertEqual(timer.phase, .focus)
        XCTAssertFalse(timer.isRunning)  // Focus still waits without autoStartFocus.
        timer.autoStartFocus = true
        timer.toggle(now: start)
        XCTAssertTrue(timer.tick(now: start.addingTimeInterval(1500)))
        XCTAssertEqual(timer.phase, .longBreak)  // Second completed session with cycles = 2.
        XCTAssertTrue(timer.tick(now: start.addingTimeInterval(1500 + 900)))
        XCTAssertEqual(timer.phase, .focus)
        XCTAssertTrue(timer.isRunning)
    }
}
