import Foundation
import Observation

/// 위치 관리 화면 상태
@Observable
@MainActor
final class LocationViewModel {
    private let repository: InventoryRepository

    private(set) var locations: [Location] = []
    var errorMessage: String?

    init(repository: InventoryRepository) {
        self.repository = repository
    }

    func load() {
        do {
            locations = try repository.fetchLocations()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func add(name: String) {
        guard Validators.isValidName(name) else {
            errorMessage = AppStrings.validationNameRequired
            return
        }
        do {
            _ = try repository.addLocation(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func rename(_ location: Location, to name: String) {
        guard Validators.isValidName(name) else {
            errorMessage = AppStrings.validationNameRequired
            return
        }
        location.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        location.updatedAt = .now
        location.needsSync = true
        do {
            try repository.saveChanges()
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ location: Location) {
        do {
            try repository.deleteLocation(location)
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
