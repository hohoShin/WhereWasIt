import Foundation

/// 물건 삭제 유스케이스 — 사진 파일 정리 포함 (Repository에서 처리)
@MainActor
struct DeleteItemUseCase {
    let repository: InventoryRepository

    func execute(item: Item) throws {
        try repository.deleteItem(item)
    }
}
