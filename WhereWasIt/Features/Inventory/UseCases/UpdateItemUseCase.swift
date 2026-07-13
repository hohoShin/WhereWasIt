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
        var expiresAt: Date?
        var warrantyExpiresAt: Date?
        var barcode: String?
    }

    func execute(item: Item, input: Input) async throws {
        guard Validators.isValidName(input.name) else {
            throw AddItemUseCase.AddItemError.nameRequired
        }
        guard let location = input.location else {
            throw AddItemUseCase.AddItemError.locationRequired
        }

        // 사진 처리: 새 파일을 먼저 쓰고, 기존 파일 삭제는 DB 저장 성공 이후로 미룬다.
        // (저장 실패 시 기존 사진을 잃거나 새 파일이 고아로 남는 불일치 방지)
        let originalPhotoPath = item.photoPath
        var newPhotoPath: String?       // 이번에 새로 기록한 파일 (실패 시 롤백 대상)
        var photoToDeleteOnSuccess: String?

        if let newPhotoData = input.newPhotoData {
            newPhotoPath = try await PhotoFileStore.saveInBackground(imageData: newPhotoData)
            photoToDeleteOnSuccess = item.photoPath
            item.photoPath = newPhotoPath
        } else if input.removePhoto, let oldPath = item.photoPath {
            photoToDeleteOnSuccess = oldPath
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
        item.expiresAt = input.expiresAt
        item.warrantyExpiresAt = input.warrantyExpiresAt
        item.barcode = input.barcode
        item.updatedAt = .now
        item.needsSync = true

        do {
            try repository.saveChanges()
        } catch {
            // 저장 실패: 방금 기록한 새 파일만 정리하고 경로를 원상 복구한다
            if let newPhotoPath {
                PhotoFileStore.delete(relativePath: newPhotoPath)
            }
            item.photoPath = originalPhotoPath
            throw error
        }

        // 저장 성공 후에야 대체/제거된 기존 파일 삭제
        if let photoToDeleteOnSuccess {
            PhotoFileStore.delete(relativePath: photoToDeleteOnSuccess)
        }
    }
}
