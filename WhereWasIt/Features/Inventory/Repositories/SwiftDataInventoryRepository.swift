import Foundation
import SwiftData

/// SwiftData ModelContext 기반 Repository 구현체
@MainActor
final class SwiftDataInventoryRepository: InventoryRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Item

    func fetchItems(query: ItemQuery) throws -> [Item] {
        // 전체 조회 후 공용 필터 적용 (View의 @Query 경로와 동일 규칙 공유)
        let items = try context.fetch(FetchDescriptor<Item>())
        return ItemFilter.apply(items, query: query)
    }

    func addItem(_ item: Item) throws {
        context.insert(item)
        try context.save()
    }

    func deleteItem(_ item: Item) throws {
        if let photoPath = item.photoPath {
            PhotoFileStore.delete(relativePath: photoPath)
        }
        context.delete(item)
        try context.save()
    }

    func saveChanges() throws {
        try context.save()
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
        try context.save()
        return location
    }

    func deleteLocation(_ location: Location) throws {
        // cascade 삭제 전 하위 Item 사진 파일 정리
        for item in location.items {
            if let photoPath = item.photoPath {
                PhotoFileStore.delete(relativePath: photoPath)
            }
        }
        context.delete(location)
        try context.save()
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
        try context.save()
        return container
    }

    func deleteContainer(_ container: Container) throws {
        // Item.container는 .nullify 규칙이므로 Item은 유지됨
        context.delete(container)
        try context.save()
    }

    // MARK: - 필터 보조

    func fetchCategories() throws -> [String] {
        let items = try context.fetch(FetchDescriptor<Item>())
        let categories = Set(items.compactMap(\.category))
        return categories.sorted()
    }
}
