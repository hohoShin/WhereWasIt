import Foundation
import SwiftData

@Model
final class Container {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date

    // 동기화 메타 (v1.2) — 기본값이 있어 lightweight migration으로 추가됨
    var updatedAt: Date = Date.now
    var needsSync: Bool = true

    var location: Location?

    @Relationship(deleteRule: .nullify, inverse: \Item.container)
    var items: [Item] = []

    init(name: String, location: Location) {
        self.id = UUID()
        self.name = name
        self.createdAt = .now
        self.location = location
        self.updatedAt = .now
        self.needsSync = true
    }
}
