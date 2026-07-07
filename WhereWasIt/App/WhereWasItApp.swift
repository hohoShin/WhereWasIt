import SwiftUI
import SwiftData

@main
@MainActor
struct WhereWasItApp: App {
    private let persistence = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            InventoryHomeView(repository: persistence.repository)
        }
        .modelContainer(persistence.container)
    }
}
