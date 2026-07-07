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
        var descriptor = FetchDescriptor<Item>()

        // 텍스트 검색: 이름/메모는 #Predicate로 처리
        // (옵셔널 체이닝 대신 ?? "" 사용 — 일부 iOS 17.x에서 옵셔널 체이닝 predicate가
        //  런타임 unsupported predicate 오류를 던지는 사례 회피)
        let text = query.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty {
            descriptor.predicate = #Predicate<Item> { item in
                item.name.localizedStandardContains(text)
                    || (item.itemDescription ?? "").localizedStandardContains(text)
            }
        }

        switch query.sort {
        case .recentFirst:
            descriptor.sortBy = [SortDescriptor(\Item.createdAt, order: .reverse)]
        case .nameAscending:
            descriptor.sortBy = [SortDescriptor(\Item.name, order: .forward)]
        }

        var items = try context.fetch(descriptor)

        // 태그 검색: SwiftData #Predicate가 [String] 컬렉션 검색을 안정적으로
        // 지원하지 않으므로 텍스트 검색 결과에 태그 일치 항목을 합집합으로 추가
        if !text.isEmpty {
            let all = try context.fetch(FetchDescriptor<Item>())
            let tagMatched = all.filter { item in
                item.tags.contains { $0.localizedStandardContains(text) }
            }
            let existingIDs = Set(items.map(\.id))
            items.append(contentsOf: tagMatched.filter { !existingIDs.contains($0.id) })
        }

        // 관계/카테고리/태그 필터는 메모리에서 적용
        if let locationID = query.locationID {
            items = items.filter { $0.location?.id == locationID }
        }
        if let containerID = query.containerID {
            items = items.filter { $0.container?.id == containerID }
        }
        if let category = query.category {
            items = items.filter { $0.category == category }
        }
        if let tag = query.tag {
            items = items.filter { $0.tags.contains(tag) }
        }

        // 태그 일치 항목이 뒤에 합쳐지므로 최종 결과에 정렬을 다시 적용
        switch query.sort {
        case .recentFirst:
            items.sort { $0.createdAt > $1.createdAt }
        case .nameAscending:
            items.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        return items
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
