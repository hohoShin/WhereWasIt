import SwiftUI

/// 수납공간 수정 폼 — 이름 변경 + 소속 위치 이동 (위치 수정 화면과 동일한 패턴)
struct ContainerEditView: View {
    private let repository: InventoryRepository
    private let container: Container
    var onSaved: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var selectedLocation: Location?
    @State private var locations: [Location] = []
    @State private var errorMessage: String?

    init(repository: InventoryRepository, container: Container, onSaved: @escaping () -> Void = {}) {
        self.repository = repository
        self.container = container
        self.onSaved = onSaved
        _name = State(initialValue: container.name)
        _selectedLocation = State(initialValue: container.location)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(AppStrings.container) {
                    TextField(AppStrings.containerNamePlaceholder, text: $name)
                }
                Section(AppStrings.location) {
                    Picker(AppStrings.selectLocation, selection: $selectedLocation) {
                        ForEach(locations) { location in
                            Text(location.name).tag(Optional(location))
                        }
                    }
                }
            }
            .navigationTitle(AppStrings.editContainer)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppStrings.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppStrings.save) { save() }
                        .disabled(!Validators.isValidName(name) || selectedLocation == nil)
                }
            }
            .onAppear { loadLocations() }
            .alert(
                errorMessage ?? "",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button(AppStrings.done, role: .cancel) {}
            }
        }
    }

    private func loadLocations() {
        do {
            locations = try repository.fetchLocations()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save() {
        guard Validators.isValidName(name), let selectedLocation else {
            errorMessage = AppStrings.validationNameRequired
            return
        }
        container.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if container.location?.id != selectedLocation.id {
            container.location = selectedLocation
            // Item은 location/container를 각각 참조하므로 함께 이동시켜 정합성 유지
            for item in container.items {
                item.location = selectedLocation
                item.updatedAt = .now
                item.needsSync = true
            }
        }
        container.updatedAt = .now
        container.needsSync = true
        do {
            try repository.saveChanges()
            onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
