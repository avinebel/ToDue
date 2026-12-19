//
//  ToDoItem.swift
//  ToDue
//
//  Created by Avi Nebel on 12/19/26.
//

import SwiftData
import Foundation

@Model
class TodoItem {
    var title: String
    var category: String
    var dueDate: Date?
    var isDone: Bool
    var createdAt: Date

    init(title: String, category: String = "General", dueDate: Date? = nil) {
        self.title = title
        self.category = category
        self.dueDate = dueDate
        self.isDone = false
        self.createdAt = Date()
    }
}
