//
//  ContentView.swift
//  ToDue
//
//  Created by Avi Nebel on 12/19/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TodoItem.createdAt, order: .reverse) private var items: [TodoItem]
    @State private var input = ""
    private let parser: TaskParser = FallbackTaskParser(primary: RemoteTaskParser(), fallback: LocalTaskParser())
    var body: some View {
        NavigationStack {
            List {
                ForEach(items) { item in
                    HStack {
                        Button { item.isDone.toggle() } label: {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                        }
                        .buttonStyle(.plain)
                        VStack(alignment: .leading) {
                            Text(item.title).strikethrough(item.isDone)
                            HStack {
                                Text(item.category)
                                if let due = item.dueDate {
                                    Text(due, format: .dateTime.weekday().month().day())
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { offsets in
                    for i in offsets { modelContext.delete(items[i]) }
                }
            }
            .navigationTitle("ToDue")
            .safeAreaInset(edge: .bottom) {
                TextField("Add a task, e.g. english hw wed", text: $input)
                    .textFieldStyle(.roundedBorder)
                    .padding()
                    .background(.bar)
                    .onSubmit { Task { await add() } }
            }
        }
    }

    private func add() async {
        let text = input.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        input = ""
        if let parsed = try? await parser.parse(text) {
            modelContext.insert(TodoItem(title: parsed.title,
                                         category: parsed.category,
                                         dueDate: parsed.dueDate))
        }
    }
}

#Preview {
    ContentView()
}
