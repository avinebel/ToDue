//
//  TaskParser.swift
//  ToDue
//
//  Created by Avi Nebel on 12/19/26.
//

import Foundation
import FirebaseFunctions

struct ParsedTask {
    var title: String
    var category: String
    var dueDate: Date?
}

protocol TaskParser {
    func parse(_ text: String) async throws -> ParsedTask
}

struct LocalTaskParser: TaskParser {
    private let weekdays: [String: Int] = [
        "sun": 1, "sunday": 1,
        "mon": 2, "monday": 2,
        "tue": 3, "tues": 3, "tuesday": 3,
        "wed": 4, "wednesday": 4,
        "thu": 5, "thur": 5, "thurs": 5, "thursday": 5,
        "fri": 6, "friday": 6,
        "sat": 7, "saturday": 7
    ]

    func parse(_ text: String) async throws -> ParsedTask {
        var words = text.split(separator: " ").map(String.init)
        var due: Date? = nil

        if let idx = words.lastIndex(where: { weekdays[$0.lowercased()] != nil }) {
            due = nextDate(forWeekday: weekdays[words[idx].lowercased()]!)
            words.remove(at: idx)
        }

        let title = words.joined(separator: " ")
        return ParsedTask(title: title.isEmpty ? text : title,
                          category: guessCategory(text),
                          dueDate: due)
    }

    private func guessCategory(_ text: String) -> String {
        let t = text.lowercased()
        if ["hw", "homework", "essay", "exam", "quiz"].contains(where: t.contains) { return "Homework" }
        if ["laundry", "dishes", "clean", "trash"].contains(where: t.contains) { return "Chores" }
        return "General"
    }

    // Strictly after today, so "wed" typed on a Wednesday means next week.
    private func nextDate(forWeekday weekday: Int) -> Date? {
        let cal = Calendar.current
        var comps = DateComponents()
        comps.weekday = weekday
        return cal.nextDate(after: cal.startOfDay(for: Date()),
                            matching: comps,
                            matchingPolicy: .nextTime)
    }
}

struct RemoteTaskParser: TaskParser {
    var categories = ["Homework", "Chores", "Work", "Errands", "Personal", "Health", "General"]

    func parse(_ text: String) async throws -> ParsedTask {
        let dayFormatter = DateFormatter()
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.calendar = Calendar.current
        dayFormatter.timeZone = .current
        dayFormatter.dateFormat = "yyyy-MM-dd"

        let callable = Functions.functions().httpsCallable("parseTask")
        let result = try await callable.call([
            "text": text,
            "categories": categories,
            "today": dayFormatter.string(from: Date())
        ])

        guard let dict = result.data as? [String: Any],
              let title = dict["title"] as? String,
              let category = dict["category"] as? String else {
            throw URLError(.cannotParseResponse)
        }

        var due: Date? = nil
        if let dateString = dict["dueDate"] as? String {
            due = dayFormatter.date(from: dateString)
            if let due0 = due, let time = dict["time"] as? String {
                let parts = time.split(separator: ":").compactMap { Int($0) }
                if parts.count == 2 {
                    due = Calendar.current.date(bySettingHour: parts[0], minute: parts[1],
                                                second: 0, of: due0)
                }
            }
        }
        return ParsedTask(title: title, category: category, dueDate: due)
    }
}

/// Tries the AI parser first, and falls back to the local one if it fails (offline, errors).
struct FallbackTaskParser: TaskParser {
    let primary: TaskParser
    let fallback: TaskParser

    func parse(_ text: String) async throws -> ParsedTask {
        do { return try await primary.parse(text) }
        catch { return try await fallback.parse(text) }
    }
}
