import ArgumentParser
import EventKit
import Foundation

private let Store = EKEventStore()
private let dateFormatter = DateFormatter()

private func formattedDate(_ date: Date?) -> String? {
    guard let date = date else { return nil }
    dateFormatter.dateStyle = .medium
    dateFormatter.timeStyle = .short
    return dateFormatter.string(from: date)
}

private func format(_ event: EKEvent, at index: Int?, calendarName: String? = nil) -> String {
    let timeString: String
    if event.isAllDay {
        let dayFormatter = DateFormatter()
        dayFormatter.dateStyle = .medium
        dayFormatter.timeStyle = .none
        let startStr = dayFormatter.string(from: event.startDate)
        if !Calendar.current.isDate(event.startDate, inSameDayAs: event.endDate.addingTimeInterval(-1)) {
            timeString = startStr + " - " + dayFormatter.string(from: event.endDate.addingTimeInterval(-1))
        } else {
            timeString = startStr
        }
    } else {
        let start = formattedDate(event.startDate) ?? ""
        let end = formattedDate(event.endDate) ?? ""
        timeString = "\(start) - \(end)"
    }

    let calString = calendarName.map { "[\($0)] " } ?? ""
    let locationString = event.location.map { " @ \($0)" } ?? ""
    let indexString = index.map { "\($0): " } ?? ""
    let allDayString = event.isAllDay ? " (all-day)" : ""

    return "\(calString)\(indexString)\(event.title ?? "<untitled>")\(allDayString) (\(timeString))\(locationString)"
}

public enum OutputFormat: String, ExpressibleByArgument {
    case json, plain
}

public enum Frequency: String, ExpressibleByArgument, CaseIterable {
    case daily
    case weekly
    case monthly
    case yearly

    public static let commaSeparatedCases = Self.allCases.map { $0.rawValue }.joined(separator: ", ")

    var ekFrequency: EKRecurrenceFrequency {
        switch self {
        case .daily: return .daily
        case .weekly: return .weekly
        case .monthly: return .monthly
        case .yearly: return .yearly
        }
    }
}

public struct RecurrenceRule {
    public let frequency: EKRecurrenceFrequency
    public let interval: Int
    public let endDate: Date?
    public let occurrenceCount: Int?
    public let daysOfWeek: [EKRecurrenceDayOfWeek]?

    public init?(from naturalLanguage: String) {
        let lowercased = naturalLanguage.lowercased()

        // Parse frequency
        var frequency: EKRecurrenceFrequency
        if lowercased.contains("daily") || lowercased.contains("every day") {
            frequency = .daily
        } else if lowercased.contains("weekly") || lowercased.contains("every week") {
            frequency = .weekly
        } else if lowercased.contains("monthly") || lowercased.contains("every month") {
            frequency = .monthly
        } else if lowercased.contains("yearly") || lowercased.contains("every year") {
            frequency = .yearly
        } else {
            return nil
        }

        self.frequency = frequency

        // Parse interval (e.g., "every 2 weeks")
        let pattern = #"every\s+(\d+)\s+(day|week|month|year)"#
        if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
           let match = regex.firstMatch(in: lowercased, range: NSRange(lowercased.startIndex..., in: lowercased)),
           let intervalRange = Range(match.range(at: 1), in: lowercased) {
            self.interval = Int(lowercased[intervalRange]) ?? 1
        } else {
            self.interval = 1
        }

        // Parse occurrence count (e.g., "for 10 times")
        let countPattern = #"for\s+(\d+)\s+times?"#
        if let regex = try? NSRegularExpression(pattern: countPattern, options: .caseInsensitive),
           let match = regex.firstMatch(in: lowercased, range: NSRange(lowercased.startIndex..., in: lowercased)),
           let countRange = Range(match.range(at: 1), in: lowercased) {
            self.occurrenceCount = Int(lowercased[countRange])
            self.endDate = nil
        } else {
            self.occurrenceCount = nil

            // Parse end date (e.g., "until Dec 2025")
            let untilPattern = #"until\s+(.+)"#
            if let regex = try? NSRegularExpression(pattern: untilPattern, options: .caseInsensitive),
               let match = regex.firstMatch(in: lowercased, range: NSRange(lowercased.startIndex..., in: lowercased)),
               let dateRange = Range(match.range(at: 1), in: lowercased) {
                let dateString = String(lowercased[dateRange])
                if let components = DateComponents(argument: dateString), let date = components.date {
                    self.endDate = date
                } else {
                    self.endDate = nil
                }
            } else {
                self.endDate = nil
            }
        }

        self.daysOfWeek = nil
    }

    public init(frequency: EKRecurrenceFrequency, interval: Int = 1, endDate: Date? = nil, occurrenceCount: Int? = nil, daysOfWeek: [EKRecurrenceDayOfWeek]? = nil) {
        self.frequency = frequency
        self.interval = interval
        self.endDate = endDate
        self.occurrenceCount = occurrenceCount
        self.daysOfWeek = daysOfWeek
    }

    public func toEKRecurrenceRule() -> EKRecurrenceRule {
        var end: EKRecurrenceEnd? = nil
        if let endDate = endDate {
            end = EKRecurrenceEnd(end: endDate)
        } else if let count = occurrenceCount {
            end = EKRecurrenceEnd(occurrenceCount: count)
        }

        return EKRecurrenceRule(
            recurrenceWith: frequency,
            interval: interval,
            daysOfTheWeek: daysOfWeek,
            daysOfTheMonth: nil,
            monthsOfTheYear: nil,
            weeksOfTheYear: nil,
            daysOfTheYear: nil,
            setPositions: nil,
            end: end
        )
    }
}

extension RecurrenceRule: ExpressibleByArgument {
    public init?(argument: String) {
        self.init(from: argument)
    }
}

public final class Calendars {
    public static func requestAccess() -> (Bool, Error?) {
        let semaphore = DispatchSemaphore(value: 0)
        var grantedAccess = false
        var returnError: Error? = nil
        if #available(macOS 14.0, *) {
            Store.requestFullAccessToEvents { granted, error in
                grantedAccess = granted
                returnError = error
                semaphore.signal()
            }
        } else {
            Store.requestAccess(to: .event) { granted, error in
                grantedAccess = granted
                returnError = error
                semaphore.signal()
            }
        }

        semaphore.wait()
        return (grantedAccess, returnError)
    }

    public func getCalendarNames() -> [String] {
        return self.getCalendars().map { $0.title }
    }

    public func showCalendars(outputFormat: OutputFormat) {
        switch outputFormat {
        case .json:
            print(encodeToJson(data: self.getCalendarNames()))
        case .plain:
            for name in self.getCalendarNames() {
                print(name)
            }
        }
    }

    public func showEvents(
        calendarName: String?,
        startDate: Date,
        endDate: Date,
        outputFormat: OutputFormat,
        sort: Sort,
        sortOrder: CustomSortOrder
    ) {
        var calendars: [EKCalendar]? = nil
        if let name = calendarName {
            calendars = [self.calendar(withName: name)]
        }

        let predicate = Store.predicateForEvents(withStart: startDate, end: endDate, calendars: calendars)
        var events = Store.events(matching: predicate)

        if sort != .none {
            events = events.sorted(by: sort.sortFunction(order: sortOrder))
        }

        switch outputFormat {
        case .json:
            print(encodeToJson(data: events))
        case .plain:
            if events.isEmpty {
                print("No events found")
            } else {
                for (i, event) in events.enumerated() {
                    let calName = calendarName == nil ? event.calendar.title : nil
                    print(format(event, at: sort == .none ? i : nil, calendarName: calName))
                }
            }
        }
    }

    public func addEvent(
        title: String,
        startDate: Date,
        endDate: Date,
        calendarName: String?,
        allDay: Bool,
        location: String?,
        notes: String?,
        url: String?,
        attendees: [String]?,
        alarms: [Int]?,
        recurrence: RecurrenceRule?,
        outputFormat: OutputFormat
    ) {
        let event = EKEvent(eventStore: Store)
        event.title = title
        event.startDate = startDate
        event.endDate = endDate
        event.isAllDay = allDay
        event.location = location
        event.notes = notes

        if let urlString = url, let eventURL = URL(string: urlString) {
            event.url = eventURL
        }

        // Add attendees
        if let attendees = attendees, !attendees.isEmpty {
            // New events created by the user are generally organized by the user.
            let participants = attendees.compactMap { createParticipant(email: $0) }
            if !participants.isEmpty {
                event.setValue(participants, forKey: "attendees")
            }
        }

        // Add alarms
        if let alarmMinutes = alarms {
            for minutes in alarmMinutes {
                let alarm = EKAlarm(relativeOffset: TimeInterval(-minutes * 60))
                event.addAlarm(alarm)
            }
        }

        // Set recurrence
        if let rule = recurrence {
            event.recurrenceRules = [rule.toEKRecurrenceRule()]
        }

        // Set calendar
        if let name = calendarName {
            event.calendar = self.calendar(withName: name)
        } else {
            event.calendar = Store.defaultCalendarForNewEvents
        }

        do {
            try Store.save(event, span: .thisEvent)
            switch outputFormat {
            case .json:
                print(encodeToJson(data: event))
            case .plain:
                print("Added '\(event.title ?? title)' to '\(event.calendar.title)'")
                print("Event ID: \(event.eventIdentifier ?? "unknown")")
            }
        } catch let error {
            print("Failed to save event with error: \(error)")
            exit(1)
        }
    }

    public func editEvent(
        identifier: String,
        newTitle: String?,
        newStartDate: Date?,
        newEndDate: Date?,
        newLocation: String?,
        newNotes: String?,
        newUrl: String?,
        newAttendees: [String]?,
        newAlarms: [Int]?,
        newCalendarName: String?,
        newAllDay: Bool?,
        newRecurrence: RecurrenceRule?
    ) {
        guard let event = Store.event(withIdentifier: identifier) else {
            print("No event found with identifier: \(identifier)")
            exit(1)
        }

        if let title = newTitle {
            event.title = title
        }
        if let start = newStartDate {
            event.startDate = start
        }
        if let end = newEndDate {
            event.endDate = end
        }
        if let location = newLocation {
            event.location = location
        }
        if let notes = newNotes {
            event.notes = notes
        }
        if let urlString = newUrl, let eventURL = URL(string: urlString) {
            event.url = eventURL
        }
        if let allDay = newAllDay {
            event.isAllDay = allDay
        }
        if let calName = newCalendarName {
            event.calendar = self.calendar(withName: calName)
        }

        if let attendees = newAttendees, !attendees.isEmpty {
            if let organizer = event.organizer, !organizer.isCurrentUser {
                 print("Cannot add attendees: You are not the organizer of this event.")
            } else {
                let participants = attendees.compactMap { createParticipant(email: $0) }
                if !participants.isEmpty {
                    event.setValue(participants, forKey: "attendees")
                }
            }
        }

        if let alarmMinutes = newAlarms {
            // Remove existing alarms
            if let existingAlarms = event.alarms {
                for alarm in existingAlarms {
                    event.removeAlarm(alarm)
                }
            }
            // Add new alarms
            for minutes in alarmMinutes {
                let alarm = EKAlarm(relativeOffset: TimeInterval(-minutes * 60))
                event.addAlarm(alarm)
            }
        }
        if let rule = newRecurrence {
            event.recurrenceRules = [rule.toEKRecurrenceRule()]
        }

        do {
            try Store.save(event, span: .futureEvents)
            print("Updated event '\(event.title ?? "<untitled>")'")
        } catch let error {
            print("Failed to update event with error: \(error)")
            exit(1)
        }
    }

    public func deleteEvent(identifier: String) {
        guard let event = Store.event(withIdentifier: identifier) else {
            print("No event found with identifier: \(identifier)")
            exit(1)
        }

        let title = event.title ?? "<untitled>"

        do {
            try Store.remove(event, span: .futureEvents)
            print("Deleted event '\(title)'")
        } catch let error {
            print("Failed to delete event with error: \(error)")
            exit(1)
        }
    }

    public func newCalendar(name: String, source requestedSourceName: String?) {
        let sources = Store.sources
        guard var source = sources.first else {
            print("No existing calendar sources were found, please create a calendar in Calendar.app")
            exit(1)
        }

        if let requestedSourceName = requestedSourceName {
            guard let requestedSource = sources.first(where: { $0.title == requestedSourceName }) else {
                print("No source named '\(requestedSourceName)'")
                exit(1)
            }
            source = requestedSource
        } else {
            let uniqueSources = Set(sources.map { $0.title })
            if uniqueSources.count > 1 {
                print("Multiple sources were found, please specify one with --source:")
                for sourceTitle in uniqueSources {
                    print("  \(sourceTitle)")
                }
                exit(1)
            }
        }

        let newCalendar = EKCalendar(for: .event, eventStore: Store)
        newCalendar.title = name
        newCalendar.source = source

        do {
            try Store.saveCalendar(newCalendar, commit: true)
            print("Created new calendar '\(newCalendar.title)'!")
        } catch let error {
            print("Failed to create new calendar with error: \(error)")
            exit(1)
        }
    }

    // MARK: - Private functions

    private func calendar(withName name: String) -> EKCalendar {
        if let calendar = self.getCalendars().find(where: { $0.title.lowercased() == name.lowercased() }) {
            return calendar
        } else {
            print("No calendar matching '\(name)'")
            exit(1)
        }
    }

    private func getCalendars() -> [EKCalendar] {
        return Store.calendars(for: .event)
            .filter { $0.allowsContentModifications }
    }

    private func createParticipant(email: String) -> EKParticipant? {
        let clazz: AnyClass? = NSClassFromString("EKAttendee")
        guard let type = clazz as? NSObject.Type else { return nil }

        // Use the proper initializer to ensure all internal state is set correctly
        let sel = NSSelectorFromString("initWithName:emailAddress:phoneNumber:url:")
        guard let method = class_getInstanceMethod(type, sel) else { return nil }

        let url = URL(string: "mailto:\(email)")
        let participant = type.init()

        typealias InitMethod = @convention(c) (AnyObject, Selector, String?, String?, String?, URL?) -> AnyObject?
        let imp = method_getImplementation(method)
        let fn = unsafeBitCast(imp, to: InitMethod.self)

        guard let result = fn(participant, sel, email, email, nil, url) else { return nil }
        return result as? EKParticipant
    }
}

private func encodeToJson(data: Encodable) -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let encoded = try! encoder.encode(data)
    return String(data: encoded, encoding: .utf8) ?? ""
}
