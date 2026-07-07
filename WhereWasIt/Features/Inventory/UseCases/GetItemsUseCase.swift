import Foundation

/// 물건 목록 조회 유스케이스 — 검색/필터/정렬 조건 적용
@MainActor
struct GetItemsUseCase {
    let repository: InventoryRepository

    func execute(query: ItemQuery = ItemQuery()) throws -> [Item] {
        try repository.fetchItems(query: query)
    }
}
