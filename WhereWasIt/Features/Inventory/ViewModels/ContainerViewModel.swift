import Foundation
import Observation

/// 특정 Location에 속한 수납공간 관리 화면 상태
@Observable
@MainActor
final class ContainerViewModel {
    private let repository: InventoryRepository
    let location: Location

    private(set) var containers: [Container] = []
    var errorMessage: String?

    init(repository: InventoryRepository, location: Location) {
        self.repository = repository
        self.location = location
    }

    func load() {
        do {
            containers = try repository.fetchContainers(in: location)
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
            _ = try repository.addContainer(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                location: location
            )
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func rename(_ container: Container, to name: String) {
        guard Validators.isValidName(name) else {
            errorMessage = AppStrings.validationNameRequired
            return
        }
        container.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        container.updatedAt = .now
        container.needsSync = true
        do {
            try repository.saveChanges()
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ container: Container) {
        do {
            try repository.deleteContainer(container)
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
