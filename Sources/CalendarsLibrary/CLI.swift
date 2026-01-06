import ArgumentParser
import Foundation

private let calendars = Calendars()

private struct ShowCalendars: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Print the names of available calendars")

    @Option(
        name: .shortAndLong,
        help: "Output format, either 'plain' or 'json'")
    var format: OutputFormat = .plain

    func run() {
        calendars.showCalendars(outputFormat: format)
    }
}

private struct Show: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Print events in a date range (defaults to today)")

    @Option(
        name: .shortAndLong,
        help: "Filter events by calendar name",
        completion: .custom(calendarNameCompletion))
    var calendar: String?

    @Option(
        name: .shortAndLong,
        help: "Start date for event search (defaults to start of today)")
    var startDate: DateComponents?

    @Option(
        name: .shortAndLong,
        help: "End date for event search (defaults to end of today)")
    var endDate: DateComponents?

    @Option(
        name: .shortAndLong,
        help: "Show events in a specific order, one of: \(Sort.commaSeparatedCases)")
    var sort: Sort = .none

    @Option(
        name: [.customShort("o"), .long],
        help: "Sort order, one of: \(CustomSortOrder.commaSeparatedCases)")
    var sortOrder: CustomSortOrder = .ascending

    @Option(
        name: .shortAndLong,
        help: "Output format, either 'plain' or 'json'")
    var format: OutputFormat = .plain

    func run() {
        let cal = Calendar.current

        // Default to today if no dates specified
        let start: Date
        let end: Date

        if let startComponents = startDate, let date = startComponents.date {
            start = date
        } else {
            start = cal.startOfDay(for: Date())
        }

        if let endComponents = endDate, let date = endComponents.date {
            // If end date has no time components (date-only input), add 1 day to span the full day
            // This is needed because EventKit's predicate treats end dates as exclusive
            if endComponents.hour == nil && endComponents.minute == nil && endComponents.second == nil {
                end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: date))!
            } else {
                end = date
            }
        } else {
            // End of today
            end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: Date()))!
        }

        calendars.showEvents(
            calendarName: self.calendar,
            startDate: start,
            endDate: end,
            outputFormat: format,
            sort: sort,
            sortOrder: sortOrder)
    }
}

private struct Add: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Add a new event to a calendar")

    @Argument(
        parsing: .remaining,
        help: "The event title")
    var title: [String]

    @Option(
        name: .shortAndLong,
        help: "Calendar to add the event to (defaults to system default)",
        completion: .custom(calendarNameCompletion))
    var calendar: String?

    @Option(
        name: .shortAndLong,
        help: "Start time of the event")
    var start: DateComponents?

    @Option(
        name: .shortAndLong,
        help: "End time of the event")
    var end: DateComponents?

    @Flag(
        name: .shortAndLong,
        help: "Mark as all-day event")
    var allDay: Bool = false

    @Option(
        name: .shortAndLong,
        help: "Location of the event")
    var location: String?

    @Option(
        name: .shortAndLong,
        help: "Notes for the event")
    var notes: String?

    @Option(
        name: .shortAndLong,
        help: "URL to attach to the event")
    var url: String?

    @Option(
        name: .shortAndLong,
        help: "Attendee email address (can specify multiple)")
    var attendee: [String] = []

    @Option(
        name: .long,
        help: "Minutes before event to trigger alarm (can specify multiple)")
    var alarm: [Int] = []

    @Option(
        name: .shortAndLong,
        help: "Recurrence rule in natural language (e.g., 'every week', 'daily for 10 times')")
    var recurrence: RecurrenceRule?

    @Option(
        name: .shortAndLong,
        help: "Output format, either 'plain' or 'json'")
    var format: OutputFormat = .plain

    func validate() throws {
        if title.isEmpty {
            throw ValidationError("Event title is required")
        }
        if !allDay && (start == nil || end == nil) {
            throw ValidationError("Non all-day events require both --start and --end times")
        }
    }

    func run() {
        let eventTitle = title.joined(separator: " ")
        let cal = Calendar.current

        let startDate: Date
        let endDate: Date

        if allDay {
            // For all-day events, default to today if no start specified
            if let s = start?.date {
                startDate = cal.startOfDay(for: s)
            } else {
                startDate = cal.startOfDay(for: Date())
            }
            // End date for all-day is next day
            if let e = end?.date {
                endDate = cal.startOfDay(for: e)
            } else {
                endDate = cal.date(byAdding: .day, value: 1, to: startDate)!
            }
        } else {
            startDate = start!.date!
            endDate = end!.date!
        }

        calendars.addEvent(
            title: eventTitle,
            startDate: startDate,
            endDate: endDate,
            calendarName: calendar,
            allDay: allDay,
            location: location,
            notes: notes,
            url: url,
            attendees: attendee.isEmpty ? nil : attendee,
            alarms: alarm.isEmpty ? nil : alarm,
            recurrence: recurrence,
            outputFormat: format)
    }
}

private struct Edit: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Edit an existing event")

    @Argument(
        help: "The event identifier (use 'show' command to find identifiers)")
    var eventId: String

    @Option(
        name: .shortAndLong,
        help: "New title for the event")
    var title: String?

    @Option(
        name: .shortAndLong,
        help: "New start time")
    var start: DateComponents?

    @Option(
        name: .shortAndLong,
        help: "New end time")
    var end: DateComponents?

    @Option(
        name: .shortAndLong,
        help: "New location")
    var location: String?

    @Option(
        name: .shortAndLong,
        help: "New notes")
    var notes: String?

    @Option(
        name: .shortAndLong,
        help: "New URL")
    var url: String?

    @Option(
        name: .shortAndLong,
        help: "New attendee email address (can specify multiple)")
    var attendee: [String] = []

    @Option(
        name: .long,
        help: "New alarm minutes before event (replaces existing alarms)")
    var alarm: [Int] = []

    @Option(
        name: .shortAndLong,
        help: "Move event to a different calendar",
        completion: .custom(calendarNameCompletion))
    var calendar: String?

    @Flag(
        name: .shortAndLong,
        help: "Mark as all-day event")
    var allDay: Bool = false

    @Option(
        name: .shortAndLong,
        help: "New recurrence rule")
    var recurrence: RecurrenceRule?

    func validate() throws {
        if title == nil && start == nil && end == nil && location == nil &&
           notes == nil && url == nil && alarm.isEmpty && calendar == nil &&
           !allDay && recurrence == nil {
            throw ValidationError("Must specify at least one field to update")
        }
    }

    func run() {
        calendars.editEvent(
            identifier: eventId,
            newTitle: title,
            newStartDate: start?.date,
            newEndDate: end?.date,
            newLocation: location,
            newNotes: notes,
            newUrl: url,
            newAttendees: attendee.isEmpty ? nil : attendee,
            newAlarms: alarm.isEmpty ? nil : alarm,
            newCalendarName: calendar,
            newAllDay: allDay ? true : nil,
            newRecurrence: recurrence)
    }
}

private struct Delete: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Delete an event")

    @Argument(
        help: "The event identifier (use 'show' command to find identifiers)")
    var eventId: String

    func run() {
        calendars.deleteEvent(identifier: eventId)
    }
}

private struct NewCalendar: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Create a new calendar")

    @Argument(
        help: "The name of the new calendar")
    var name: String

    @Option(
        name: .shortAndLong,
        help: "The source for the calendar (iCloud, local, etc.)")
    var source: String?

    func run() {
        calendars.newCalendar(name: name, source: source)
    }
}

func calendarNameCompletion(_ arguments: [String]) -> [String] {
    return calendars.getCalendarNames().map { $0.replacingOccurrences(of: ":", with: "\\:") }
}

public struct CLI: ParsableCommand {
    public static let configuration = CommandConfiguration(
        commandName: "calendars-cli",
        abstract: "Interact with macOS Calendar from the command line",
        subcommands: [
            ShowCalendars.self,
            Show.self,
            Add.self,
            Edit.self,
            Delete.self,
            NewCalendar.self,
        ]
    )

    public init() {}
}
