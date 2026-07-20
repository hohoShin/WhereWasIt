import Foundation
import Observation

/// 물건 등록/수정 폼 상태
@Observable
@MainActor
final class ItemFormViewModel {
    private let repository: InventoryRepository
    private let addItem: AddItemUseCase
    private let updateItem: UpdateItemUseCase

    /// 수정 모드일 때만 존재
    private let editingItem: Item?

    // 폼 필드
    var name: String = ""
    var itemDescription: String = ""
    var selectedLocation: Location?
    var selectedContainer: Container?
    var category: String?
    var tagsText: String = ""
    var hasPurchaseDate: Bool = false
    var purchasedAt: Date = .now
    var priceText: String = ""
    var hasExpiresAt: Bool = false
    var expiresAt: Date = .now
    var hasWarrantyExpiresAt: Bool = false
    var warrantyExpiresAt: Date = .now
    var barcode: String?

    // 사진 상태
    var photoData: Data?            // 새로 선택한 사진
    var existingPhotoPath: String?  // 수정 모드의 기존 사진
    var removeExistingPhoto: Bool = false

    var errorMessage: String?
    private(set) var locations: [Location] = []
    private(set) var containers: [Container] = []

    var isEditMode: Bool { editingItem != nil }

    var canSave: Bool {
        Validators.isValidName(name) && selectedLocation != nil
    }

    init(repository: InventoryRepository, item: Item? = nil, initialBarcode: String? = nil) {
        self.repository = repository
        self.addItem = AddItemUseCase(repository: repository)
        self.updateItem = UpdateItemUseCase(repository: repository)
        self.editingItem = item

        if let item {
            name = item.name
            itemDescription = item.itemDescription ?? ""
            selectedLocation = item.location
            selectedContainer = item.container
            category = item.category
            tagsText = item.tags.joined(separator: ", ")
            if let purchased = item.purchasedAt {
                hasPurchaseDate = true
                purchasedAt = purchased
            }
            if let price = item.price {
                priceText = String(format: "%.0f", price)
            }
            if let expires = item.expiresAt {
                hasExpiresAt = true
                expiresAt = expires
            }
            if let warranty = item.warrantyExpiresAt {
                hasWarrantyExpiresAt = true
                warrantyExpiresAt = warranty
            }
            barcode = item.barcode
            existingPhotoPath = item.photoPath
        } else {
            barcode = initialBarcode
        }
    }

    func load() {
        do {
            locations = try repository.fetchLocations()
            reloadContainers()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// OCR로 인식한 텍스트를 비어있는 필드에만 채운다 (이미 입력된 값은 덮어쓰지 않음)
    func applyRecognized(name: String?, description: String?, price: Double?) {
        if self.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let name {
            self.name = name
        }
        if itemDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let description {
            itemDescription = description
        }
        if priceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let price {
            priceText = String(format: "%.0f", price)
        }
    }

    /// 위치 변경 시 해당 위치의 수납공간 목록 갱신
    func reloadContainers() {
        do {
            if let selectedLocation {
                containers = try repository.fetchContainers(in: selectedLocation)
                // 다른 위치의 수납공간이 선택돼 있으면 해제
                if let selectedContainer,
                   selectedContainer.location?.id != selectedLocation.id {
                    self.selectedContainer = nil
                }
            } else {
                containers = []
                selectedContainer = nil
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 저장 성공 시 true 반환
    func save() async -> Bool {
        let tags = Validators.parseTags(tagsText)
        let price = Double(priceText.replacingOccurrences(of: ",", with: ""))
        let purchased: Date? = hasPurchaseDate ? purchasedAt : nil
        let expires: Date? = hasExpiresAt ? expiresAt.startOfDayLocal : nil
        let warranty: Date? = hasWarrantyExpiresAt ? warrantyExpiresAt.startOfDayLocal : nil
        let description = itemDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBarcode = barcode?.trimmingCharacters(in: .whitespacesAndNewlines)
        let barcodeValue: String? = (trimmedBarcode?.isEmpty ?? true) ? nil : trimmedBarcode

        do {
            if let editingItem {
                try await updateItem.execute(item: editingItem, input: .init(
                    name: name,
                    location: selectedLocation,
                    container: selectedContainer,
                    itemDescription: description,
                    newPhotoData: photoData,
                    removePhoto: removeExistingPhoto,
                    category: category,
                    tags: tags,
                    purchasedAt: purchased,
                    price: price,
                    expiresAt: expires,
                    warrantyExpiresAt: warranty,
                    barcode: barcodeValue
                ))
            } else {
                try await addItem.execute(.init(
                    name: name,
                    location: selectedLocation,
                    container: selectedContainer,
                    itemDescription: description,
                    photoData: photoData,
                    category: category,
                    tags: tags,
                    purchasedAt: purchased,
                    price: price,
                    expiresAt: expires,
                    warrantyExpiresAt: warranty,
                    barcode: barcodeValue
                ))
            }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
