import Foundation

/// 물건 수정 유스케이스 — 필드 갱신 + 사진 교체 처리
@MainActor
struct UpdateItemUseCase {
    let repository: InventoryRepository

    struct Input {
        var name: String
        var location: Location?
        var container: Container?
        var itemDescription: String?
        /// nil이면 사진 유지, 값이 있으면 교체
        var newPhotoData: Data?
        /// true면 기존 사진 제거 (newPhotoData보다 우선순위 낮음)
        var removePhoto: Bool = false
        var category: String?
        var tags: [String]
        var purchasedAt: Date?
        var price: Double?
    }

    func execute(item: Item, input: Input) throws {
        guard Validators.isValidName(input.name) else {
            throw AddItemUseCase.AddItemError.nameRequired
        }
        guard let location = input.location else {
            throw AddItemUseCase.AddItemError.locationRequired
        }

        if let newPhotoData = input.newPhotoData {
            if let oldPath = item.photoPath {
                PhotoFileStore.delete(relativePath: oldPath)
            }
            item.photoPath = try PhotoFileStore.save(imageData: newPhotoData)
        } else if input.removePhoto, let oldPath = item.photoPath {
            PhotoFileStore.delete(relativePath: oldPath)
            item.photoPath = nil
        }

        item.name = input.name.trimmingCharacters(in: .whitespacesAndNewlines)
        item.location = location
        item.container = input.container
        item.itemDescription = input.itemDescription?.isEmpty == true ? nil : input.itemDescription
        item.category = input.category
        item.tags = input.tags
        item.purchasedAt = input.purchasedAt
        item.price = input.price
        item.updatedAt = .now
        item.needsSync = true

        try repository.saveChanges()
    }
}
