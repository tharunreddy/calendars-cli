import EventKit

extension EKEvent: @retroactive Encodable {
    private enum EncodingKeys: String, CodingKey {
        case identifier
        case title
        case startDate
        case endDate
        case isAllDay
        case calendar
        case location
        case notes
        case url
        case alarms
        case recurrenceRules
        case organizer
        case attendees
        case lastModified
        case creationDate
        case availability
        case status
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: EncodingKeys.self)

        try container.encode(self.eventIdentifier, forKey: .identifier)
        try container.encode(self.title, forKey: .title)
        try container.encode(format(self.startDate), forKey: .startDate)
        try container.encode(format(self.endDate), forKey: .endDate)
        try container.encode(self.isAllDay, forKey: .isAllDay)
        try container.encode(self.calendar.title, forKey: .calendar)

        try container.encodeIfPresent(self.location, forKey: .location)
        try container.encodeIfPresent(self.notes, forKey: .notes)
        try container.encodeIfPresent(self.url?.absoluteString, forKey: .url)

        // Encode alarms as minutes before event
        if let alarms = self.alarms {
            let alarmMinutes = alarms.map { Int(-$0.relativeOffset / 60) }
            try container.encode(alarmMinutes, forKey: .alarms)
        }

        // Encode recurrence rules
        if let rules = self.recurrenceRules {
            let ruleStrings = rules.map { describeRecurrenceRule($0) }
            try container.encode(ruleStrings, forKey: .recurrenceRules)
        }

        // Encode organizer
        if let organizer = self.organizer {
            try container.encodeIfPresent(organizer.name, forKey: .organizer)
        }

        // Encode attendees
        if let attendees = self.attendees {
            let attendeeNames = attendees.compactMap { $0.name }
            try container.encode(attendeeNames, forKey: .attendees)
        }

        if let lastModified = self.lastModifiedDate {
            try container.encode(format(lastModified), forKey: .lastModified)
        }

        if let creationDate = self.creationDate {
            try container.encode(format(creationDate), forKey: .creationDate)
        }

        try container.encode(self.availability.rawValue, forKey: .availability)
        try container.encode(self.status.rawValue, forKey: .status)
    }

    private func format(_ date: Date?) -> String? {
        guard let date = date else { return nil }
        if #available(macOS 12.0, *) {
            return date.ISO8601Format()
        } else {
            return date.description(with: .current)
        }
    }

    private func describeRecurrenceRule(_ rule: EKRecurrenceRule) -> String {
        var description = ""

        switch rule.frequency {
        case .daily:
            description = rule.interval == 1 ? "Daily" : "Every \(rule.interval) days"
        case .weekly:
            description = rule.interval == 1 ? "Weekly" : "Every \(rule.interval) weeks"
        case .monthly:
            description = rule.interval == 1 ? "Monthly" : "Every \(rule.interval) months"
        case .yearly:
            description = rule.interval == 1 ? "Yearly" : "Every \(rule.interval) years"
        @unknown default:
            description = "Unknown frequency"
        }

        if let end = rule.recurrenceEnd {
            if let endDate = end.endDate {
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                description += " until \(formatter.string(from: endDate))"
            } else if end.occurrenceCount > 0 {
                description += " for \(end.occurrenceCount) times"
            }
        }

        return description
    }
}
