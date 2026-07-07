import Foundation
import Observation

/// 물건 목록 화면 상태 — 검색/필터/정렬
/// 상태 변경은 반드시 setter 메서드를 통해 수행 (변경 후 load 보장)
@Observable
@MainActor
final class ItemListViewModel {
    private let getItems: GetItemsUseCase
    private let deleteItem: DeleteItemUseCase
    private let repository: InventoryRepository

    private(set) var items: [Item] = []
    private(set) var categories: [String] = []
    private(set) var locations: [Location] = []
    var errorMessage: String?

    // 검색/필터 상태 (읽기 전용 노출, 변경은 setter 메서드로)
    private(set) var searchText: String = ""
    private(set) var selectedLocation: Location?
    private(set) var selectedCategory: String?
    private(set) var sort: ItemQuery.Sort = .recentFirst

    var hasActiveFilter: Bool {
        selectedLocation != nil || selectedCategory != nil
    }

    var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(repository: InventoryRepository) {
        self.repository = repository
        self.getItems = GetItemsUseCase(repository: repository)
        self.deleteItem = DeleteItemUseCase(repository: repository)
    }

    func load() {
        do {
            var query = ItemQuery()
            query.searchText = searchText
            query.locationID = selectedLocation?.id
            query.category = selectedCategory
            query.sort = sort

            items = try getItems.execute(query: query)
            categories = try repository.fetchCategories()
            locations = try repository.fetchLocations()
        } catch {
            errorMessage = error.localizedDescription
            AppLogger.ui.error("Item 목록 로드 실패: \(error.localizedDescription)")
        }
    }

    // MARK: - 상태 변경 (변경 즉시 재조회)

    func setSearchText(_ text: String) {
        guard searchText != text else { return }
        searchText = text
        load()
    }

    func setLocation(_ location: Location?) {
        selectedLocation = location
        load()
    }

    func setCategory(_ category: String?) {
        selectedCategory = category
        load()
    }

    func setSort(_ newSort: ItemQuery.Sort) {
        sort = newSort
        load()
    }

    func clearFilters() {
        selectedLocation = nil
        selectedCategory = nil
        load()
    }

    func delete(_ item: Item) {
        do {
            try deleteItem.execute(item: item)
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
