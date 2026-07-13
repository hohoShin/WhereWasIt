import Foundation
import SwiftData

@Model
final class Item {
    @Attribute(.unique) var id: UUID
    var name: String
    var itemDescription: String?
    var photoPath: String?
    var category: String?
    var tags: [String]
    var purchasedAt: Date?
    var price: Double?
    var createdAt: Date

    // 동기화 메타 (v1.2) — 기본값이 있어 lightweight migration으로 추가됨
    var updatedAt: Date = Date.now
    var needsSync: Bool = true

    // v1.1 — 기본값이 있어 lightweight migration으로 추가됨
    var expiresAt: Date?          // 유통기한 (자정 정규화된 날짜)
    var warrantyExpiresAt: Date?  // 보증기한
    var barcode: String?          // 바코드 값 (EAN-13 등 원문 문자열)

    var location: Location?
    var container: Container?

    init(
        name: String,
        location: Location,
        container: Container? = nil,
        itemDescription: String? = nil,
        photoPath: String? = nil,
        category: String? = nil,
        tags: [String] = [],
        purchasedAt: Date? = nil,
        price: Double? = nil,
        expiresAt: Date? = nil,
        warrantyExpiresAt: Date? = nil,
        barcode: String? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.location = location
        self.container = container
        self.itemDescription = itemDescription
        self.photoPath = photoPath
        self.category = category
        self.tags = tags
        self.purchasedAt = purchasedAt
        self.price = price
        self.createdAt = .now
        self.updatedAt = .now
        self.needsSync = true
        self.expiresAt = expiresAt
        self.warrantyExpiresAt = warrantyExpiresAt
        self.barcode = barcode
    }
}

extension Item {
    /// 위치 경로 문자열 (예: "거실 > TV장 > 왼쪽 서랍" 형태 중 Location > Container 2단)
    var locationPath: String {
        var parts: [String] = []
        if let location { parts.append(location.name) }
        if let container { parts.append(container.name) }
        return parts.isEmpty ? AppStrings.noLocation : parts.joined(separator: " > ")
    }
}
