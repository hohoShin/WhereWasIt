import Foundation
import SwiftData

@Model
final class Location {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Container.location)
    var containers: [Container] = []

    @Relationship(deleteRule: .cascade, inverse: \Item.location)
    var items: [Item] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = .now
    }
}
