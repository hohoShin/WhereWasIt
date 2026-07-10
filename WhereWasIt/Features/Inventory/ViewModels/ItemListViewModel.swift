import Foundation
import Observation

/// 물건 목록 화면의 검색/필터/정렬 상태.
/// 실제 목록 데이터는 View의 @Query가 라이브로 제공하고, 여기서는 조회 조건만 관리한다.
@Observable
@MainActor
final class ItemListViewModel {
    private let deleteItem: DeleteItemUseCase

    var errorMessage: String?

    // 검색/필터 상태 (읽기 전용 노출, 변경은 setter 메서드로)
    private(set) var searchText: String = ""
    // 선택된 위치를 객체가 아닌 ID로 보관 — 삭제된 Location 참조로 인한 크래시 방지
    private(set) var selectedLocationID: UUID?
    private(set) var selectedCategory: String?
    private(set) var sort: ItemQuery.Sort = .recentFirst

    var hasActiveFilter: Bool {
        selectedLocationID != nil || selectedCategory != nil
    }

    var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 현재 상태로 구성한 조회 조건 (View가 @Query 결과에 적용)
    var query: ItemQuery {
        var query = ItemQuery()
        query.searchText = searchText
        query.locationID = selectedLocationID
        query.category = selectedCategory
        query.sort = sort
        return query
    }

    init(repository: InventoryRepository) {
        self.deleteItem = DeleteItemUseCase(repository: repository)
    }

    // MARK: - 상태 변경

    func setSearchText(_ text: String) {
        guard searchText != text else { return }
        searchText = text
    }

    func setLocation(_ id: UUID?) {
        selectedLocationID = id
    }

    func setCategory(_ category: String?) {
        selectedCategory = category
    }

    func setSort(_ newSort: ItemQuery.Sort) {
        sort = newSort
    }

    func clearFilters() {
        selectedLocationID = nil
        selectedCategory = nil
    }

    func delete(_ item: Item) {
        do {
            try deleteItem.execute(item: item)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
