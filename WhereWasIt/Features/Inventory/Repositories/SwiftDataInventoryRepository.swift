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
