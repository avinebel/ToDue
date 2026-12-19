//
//  ToDueApp.swift
//  ToDue
//
//  Created by Avi Nebel on 12/19/26.
//

import SwiftUI
import SwiftData

@main
struct ToDueApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: TodoItem.self)
    }
}
