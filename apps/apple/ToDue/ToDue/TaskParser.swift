//
//  TaskParser.swift
//  ToDue
//
//  Created by Avi Nebel on 12/19/26.
//

import Foundation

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
