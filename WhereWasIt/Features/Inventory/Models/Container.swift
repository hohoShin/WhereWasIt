import Foundation
import SwiftData

@Model
final class Container {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date

    var location: Location?

    @Relationship(deleteRule: .nullify, inverse: \Item.container)
    var items: [Item] = []

    init(name: String, location: Location) {
        self.id = UUID()
        self.name = name
        self.createdAt = .now
        self.location = location
    }
}
