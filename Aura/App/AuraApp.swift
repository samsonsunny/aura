import SwiftData
import SwiftUI

@main
struct AuraApp: App {
    private let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: Schema(versionedSchema: AuraSchemaV1.self))
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}
