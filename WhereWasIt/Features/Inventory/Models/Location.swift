import Foundation
import SwiftData

@Model
final class Location {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date

    // 동기화 메타 (v1.2) — 기본값이 있어 lightweight migration으로 추가됨
    var updatedAt: Date = Date.now
    var needsSync: Bool = true

    @Relationship(deleteRule: .cascade, inverse: \Container.location)
    var containers: [Container] = []

    @Relationship(deleteRule: .cascade, inverse: \Item.location)
    var items: [Item] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = .now
        self.updatedAt = .now
        self.needsSync = true
    }
}
