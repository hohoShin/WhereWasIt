import SwiftUI

/// 위치 정보 전용 수정 폼 (물건 수정 화면과 동일한 패턴)
struct LocationEditView: View {
    private let repository: InventoryRepository
    private let location: Location
    var onSaved: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var errorMessage: String?

    init(repository: InventoryRepository, location: Location, onSaved: @escaping () -> Void = {}) {
        self.repository = repository
        self.location = location
        self.onSaved = onSaved
        _name = State(initialValue: location.name)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(AppStrings.locationName) {
                    TextField(AppStrings.locationNamePlaceholder, text: $name)
                }
            }
            .navigationTitle(AppStrings.editLocation)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppStrings.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppStrings.save) { save() }
                        .disabled(!Validators.isValidName(name))
                }
            }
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

    private func save() {
        guard Validators.isValidName(name) else {
            errorMessage = AppStrings.validationNameRequired
            return
        }
        location.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        // 동기화 push 대상으로 표시 — 누락 시 로컬만 바뀌고 원격에 반영되지 않음
        location.updatedAt = .now
        location.needsSync = true
        do {
            try repository.saveChanges()
            onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
