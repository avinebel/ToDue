//
//  ToDueApp.swift
//  ToDue
//
//  Created by Avi Nebel on 12/19/26.
//

import SwiftUI
import SwiftData
import FirebaseCore
import FirebaseFunctions

@main
struct ToDueApp: App {
    init() {
        FirebaseApp.configure()
        #if DEBUG
        // Talk to the local emulator while developing.
        Functions.functions().useEmulator(withHost: "127.0.0.1", port: 5001)
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: TodoItem.self)
    }
}
