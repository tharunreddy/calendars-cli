import XCTest
@testable import CalendarsLibrary

final class NaturalLanguageTests: XCTestCase {
    func testTomorrow() {
        let components = DateComponents(argument: "tomorrow")
        XCTAssertNotNil(components)
    }

    func testToday() {
        let components = DateComponents(argument: "today")
        XCTAssertNotNil(components)
    }

    func testYesterday() {
        let components = DateComponents(argument: "yesterday")
        XCTAssertNotNil(components)
    }

    func testTime() {
        let components = DateComponents(argument: "2pm")
        XCTAssertNotNil(components)
        XCTAssertEqual(components?.hour, 14)
    }

    func testTomorrowWithTime() {
        let components = DateComponents(argument: "tomorrow 9am")
        XCTAssertNotNil(components)
        XCTAssertEqual(components?.hour, 9)
    }

    func testRecurrenceDaily() {
        let rule = RecurrenceRule(from: "every day")
        XCTAssertNotNil(rule)
        XCTAssertEqual(rule?.frequency, .daily)
        XCTAssertEqual(rule?.interval, 1)
    }

    func testRecurrenceWeekly() {
        let rule = RecurrenceRule(from: "every week")
        XCTAssertNotNil(rule)
        XCTAssertEqual(rule?.frequency, .weekly)
    }

    func testRecurrenceWithInterval() {
        let rule = RecurrenceRule(from: "every 2 weeks")
        XCTAssertNotNil(rule)
        XCTAssertEqual(rule?.frequency, .weekly)
        XCTAssertEqual(rule?.interval, 2)
    }

    func testRecurrenceWithCount() {
        let rule = RecurrenceRule(from: "daily for 10 times")
        XCTAssertNotNil(rule)
        XCTAssertEqual(rule?.frequency, .daily)
        XCTAssertEqual(rule?.occurrenceCount, 10)
    }
}
