import ArgumentParser
import EventKit

public enum Sort: String, Decodable, ExpressibleByArgument, CaseIterable {
    case none
    case startDate = "start-date"
    case endDate = "end-date"
    case title

    public static let commaSeparatedCases = Self.allCases.map { $0.rawValue }.joined(separator: ", ")

    func sortFunction(order: CustomSortOrder) -> (EKEvent, EKEvent) -> Bool {
        let dateComparison: (Date, Date) -> Bool = order == .ascending ? (<) : (>)
        let stringComparison: (String, String) -> Bool = order == .ascending ? (<) : (>)

        switch self {
        case .none:
            return { _, _ in fatalError("Cannot sort by none") }
        case .startDate:
            return { dateComparison($0.startDate, $1.startDate) }
        case .endDate:
            return { dateComparison($0.endDate, $1.endDate) }
        case .title:
            return { stringComparison($0.title ?? "", $1.title ?? "") }
        }
    }
}

public enum CustomSortOrder: String, Decodable, ExpressibleByArgument, CaseIterable {
    case ascending
    case descending

    public static let commaSeparatedCases = Self.allCases.map { $0.rawValue }.joined(separator: ", ")
}
