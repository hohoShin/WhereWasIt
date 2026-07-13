import Foundation

/// Supabase 테이블 행과 1:1 대응하는 DTO
/// user_id는 DB default(auth.uid())가 채우므로 클라이언트에서 보내지 않음

struct RemoteLocation: Codable {
    var id: UUID
    var name: String
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, name
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
    }

    init(from location: Location) {
        id = location.id
        name = location.name
        createdAt = location.createdAt
        updatedAt = location.updatedAt
        deletedAt = nil
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        // deleted_at은 nil이면 키 생략 — upsert가 원격 soft delete를 되살리지 않도록
        try container.encodeIfPresent(deletedAt, forKey: .deletedAt)
    }
}

struct RemoteContainer: Codable {
    var id: UUID
    var locationID: UUID?
    var name: String
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, name
        case locationID = "location_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
    }

    init(from container: Container) {
        id = container.id
        locationID = container.location?.id
        name = container.name
        createdAt = container.createdAt
        updatedAt = container.updatedAt
        deletedAt = nil
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        // nil을 명시적 null로 인코딩 — "값 지움"이 원격에도 반영되도록
        // (합성 인코딩의 encodeIfPresent는 키를 생략해 원격 구값이 유지됨)
        try encodeNullable(locationID, forKey: .locationID, in: &container)
        try container.encodeIfPresent(deletedAt, forKey: .deletedAt)
    }
}

struct RemoteItem: Codable {
    var id: UUID
    var locationID: UUID?
    var containerID: UUID?
    var name: String
    var itemDescription: String?
    var photoPath: String?
    var category: String?
    var tags: [String]
    var purchasedAt: Date?
    var price: Double?
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?
    var expiresAt: Date?
    var warrantyExpiresAt: Date?
    var barcode: String?

    enum CodingKeys: String, CodingKey {
        case id, name, category, tags, price, barcode
        case locationID = "location_id"
        case containerID = "container_id"
        case itemDescription = "item_description"
        case photoPath = "photo_path"
        case purchasedAt = "purchased_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
        case expiresAt = "expires_at"
        case warrantyExpiresAt = "warranty_expires_at"
    }

    init(from item: Item) {
        id = item.id
        locationID = item.location?.id
        containerID = item.container?.id
        name = item.name
        itemDescription = item.itemDescription
        photoPath = item.photoPath
        category = item.category
        tags = item.tags
        purchasedAt = item.purchasedAt
        price = item.price
        createdAt = item.createdAt
        updatedAt = item.updatedAt
        deletedAt = nil
        expiresAt = item.expiresAt
        warrantyExpiresAt = item.warrantyExpiresAt
        barcode = item.barcode
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(tags, forKey: .tags)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        // nil을 명시적 null로 인코딩 — "값 지움"이 원격에도 반영되도록
        try encodeNullable(locationID, forKey: .locationID, in: &container)
        try encodeNullable(containerID, forKey: .containerID, in: &container)
        try encodeNullable(itemDescription, forKey: .itemDescription, in: &container)
        try encodeNullable(photoPath, forKey: .photoPath, in: &container)
        try encodeNullable(category, forKey: .category, in: &container)
        try encodeNullable(purchasedAt, forKey: .purchasedAt, in: &container)
        try encodeNullable(price, forKey: .price, in: &container)
        try encodeNullable(expiresAt, forKey: .expiresAt, in: &container)
        try encodeNullable(warrantyExpiresAt, forKey: .warrantyExpiresAt, in: &container)
        try encodeNullable(barcode, forKey: .barcode, in: &container)
        try container.encodeIfPresent(deletedAt, forKey: .deletedAt)
    }
}

/// nil이면 명시적 JSON null, 값이 있으면 그대로 인코딩
private func encodeNullable<T: Encodable, K: CodingKey>(
    _ value: T?,
    forKey key: K,
    in container: inout KeyedEncodingContainer<K>
) throws {
    if let value {
        try container.encode(value, forKey: key)
    } else {
        try container.encodeNil(forKey: key)
    }
}
