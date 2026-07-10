import Foundation
import SwiftData

/// SwiftData ModelContext 기반 Repository 구현체
@MainActor
final class SwiftDataInventoryRepository: InventoryRepository {
    private let context: ModelContext

    /// 로컬 변경 저장 성공 시 호출 (SyncEngine push 트리거)
    var onLocalChange: (() -> Void)?

    init(context: ModelContext) {
        self.context = context
    }

    /// 저장 실패 시 메모리 변경분을 롤백 — 로컬에 커밋되지 않은 데이터가
    /// 이후 동기화로 원격에 올라가는 것을 방지 (로컬 = 단일 진실 원천)
    private func saveOrRollback() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    // MARK: - Item

    func fetchItems(query: ItemQuery) throws -> [Item] {
        // 전체 조회 후 공용 필터 적용 (View의 @Query 경로와 동일 규칙 공유)
        let items = try context.fetch(FetchDescriptor<Item>())
        return ItemFilter.apply(items, query: query)
    }

    func addItem(_ item: Item) throws {
        context.insert(item)
        try saveOrRollback()
        onLocalChange?()
    }

    func deleteItem(_ item: Item) throws {
        if let photoPath = item.photoPath {
            PhotoFileStore.delete(relativePath: photoPath)
        }
        context.insert(PendingDeletion(entityID: item.id, entityType: .item))
        context.delete(item)
        try saveOrRollback()
        onLocalChange?()
    }

    func saveChanges() throws {
        try saveOrRollback()
        onLocalChange?()
    }

    // MARK: - Location

    func fetchLocations() throws -> [Location] {
        let descriptor = FetchDescriptor<Location>(
            sortBy: [SortDescriptor(\Location.createdAt, order: .forward)]
        )
        return try context.fetch(descriptor)
    }

    func addLocation(name: String) throws -> Location {
        let location = Location(name: name)
        context.insert(location)
        try saveOrRollback()
        onLocalChange?()
        return location
    }

    func deleteLocation(_ location: Location) throws {
        // cascade 삭제 전 하위 Item 사진 파일 정리 + 원격 soft delete는 cascade되지
        // 않으므로 하위 Container/Item까지 톰스톤을 모두 기록
        for item in location.items {
            if let photoPath = item.photoPath {
                PhotoFileStore.delete(relativePath: photoPath)
            }
            context.insert(PendingDeletion(entityID: item.id, entityType: .item))
        }
        for container in location.containers {
            context.insert(PendingDeletion(entityID: container.id, entityType: .container))
        }
        context.insert(PendingDeletion(entityID: location.id, entityType: .location))
        context.delete(location)
        try saveOrRollback()
        onLocalChange?()
    }

    // MARK: - Container

    func fetchContainers(in location: Location?) throws -> [Container] {
        let descriptor = FetchDescriptor<Container>(
            sortBy: [SortDescriptor(\Container.createdAt, order: .forward)]
        )
        let containers = try context.fetch(descriptor)
        guard let location else { return containers }
        return containers.filter { $0.location?.id == location.id }
    }

    func addContainer(name: String, location: Location) throws -> Container {
        let container = Container(name: name, location: location)
        context.insert(container)
        try saveOrRollback()
        onLocalChange?()
        return container
    }

    func deleteContainer(_ container: Container) throws {
        // Item.container는 .nullify 규칙이므로 Item은 유지됨
        // → 소속이 바뀐 Item들은 변경분으로 표시해 원격에도 반영
        for item in container.items {
            item.updatedAt = .now
            item.needsSync = true
        }
        context.insert(PendingDeletion(entityID: container.id, entityType: .container))
        context.delete(container)
        try saveOrRollback()
        onLocalChange?()
    }

    // MARK: - 필터 보조

    func fetchCategories() throws -> [String] {
        let items = try context.fetch(FetchDescriptor<Item>())
        let categories = Set(items.compactMap(\.category))
        return categories.sorted()
    }
}
