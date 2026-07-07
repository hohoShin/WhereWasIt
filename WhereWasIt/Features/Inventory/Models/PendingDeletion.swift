import Foundation
import SwiftData

/// 오프라인 삭제 전파용 톰스톤 — push 성공 시 제거
@Model
final class PendingDeletion {
    enum EntityType: String {
        case item
        case container
        case location

        /// 원격 테이블명
        var tableName: String {
            switch self {
            case .item: "items"
            case .container: "containers"
            case .location: "locations"
            }
        }
    }

    var entityID: UUID
    /// EntityType.rawValue (SwiftData 저장용 String)
    var entityTypeRaw: String
    var deletedAt: Date

    var entityType: EntityType? { EntityType(rawValue: entityTypeRaw) }

    init(entityID: UUID, entityType: EntityType) {
        self.entityID = entityID
        self.entityTypeRaw = entityType.rawValue
        self.deletedAt = .now
    }
}
