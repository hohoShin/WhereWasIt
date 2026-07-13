import Foundation

/// 물건 등록 유스케이스 — 검증 + 사진 저장 + 영속화
@MainActor
struct AddItemUseCase {
    enum AddItemError: LocalizedError {
        case nameRequired
        case locationRequired

        var errorDescription: String? {
            switch self {
            case .nameRequired: AppStrings.validationNameRequired
            case .locationRequired: AppStrings.validationLocationRequired
            }
        }
    }

    let repository: InventoryRepository

    struct Input {
        var name: String
        var location: Location?
        var container: Container?
        var itemDescription: String?
        var photoData: Data?
        var category: String?
        var tags: [String]
        var purchasedAt: Date?
        var price: Double?
        var expiresAt: Date?
        var warrantyExpiresAt: Date?
        var barcode: String?
    }

    @discardableResult
    func execute(_ input: Input) async throws -> Item {
        guard Validators.isValidName(input.name) else {
            throw AddItemError.nameRequired
        }
        guard let location = input.location else {
            throw AddItemError.locationRequired
        }

        var photoPath: String?
        if let photoData = input.photoData {
            photoPath = try await PhotoFileStore.saveInBackground(imageData: photoData)
        }

        let item = Item(
            name: input.name.trimmingCharacters(in: .whitespacesAndNewlines),
            location: location,
            container: input.container,
            itemDescription: input.itemDescription?.isEmpty == true ? nil : input.itemDescription,
            photoPath: photoPath,
            category: input.category,
            tags: input.tags,
            purchasedAt: input.purchasedAt,
            price: input.price,
            expiresAt: input.expiresAt,
            warrantyExpiresAt: input.warrantyExpiresAt,
            barcode: input.barcode
        )
        do {
            try repository.addItem(item)
        } catch {
            // 저장 실패 시 방금 기록한 사진 파일이 고아로 남지 않도록 정리
            if let photoPath {
                PhotoFileStore.delete(relativePath: photoPath)
            }
            throw error
        }
        return item
    }
}
