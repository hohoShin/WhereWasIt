import SwiftUI

/// 위치 상세 — 정보 확인, 수정/삭제, 수납공간 관리로 이동
struct LocationDetailView: View {
    private let repository: InventoryRepository
    let location: Location

    @Environment(\.dismiss) private var dismiss
    @State private var showingEditSheet = false
    @State private var showingDeleteConfirm = false
    @State private var errorMessage: String?

    init(repository: InventoryRepository, location: Location) {
        self.repository = repository
        self.location = location
    }

    var body: some View {
        List {
            Section {
                infoRow(label: AppStrings.locationName, value: location.name)
                infoRow(
                    label: "등록일",
                    value: location.createdAt.formatted(date: .abbreviated, time: .omitted)
                )
                infoRow(label: AppStrings.container, value: "\(location.containers.count)")
                infoRow(label: AppStrings.tabItems, value: "\(location.items.count)")
            }

            Section {
                NavigationLink {
                    ContainerListView(repository: repository, location: location)
                } label: {
                    Label(
                        "\(AppStrings.container) 관리 (\(location.containers.count))",
                        systemImage: "archivebox"
                    )
                }
            }
        }
        .navigationTitle(location.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Label(AppStrings.edit, systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Label(AppStrings.delete, systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            LocationEditView(repository: repository, location: location)
        }
        .confirmationDialog(
            "'\(location.name)' 위치를 삭제할까요?\n속한 수납공간과 물건도 함께 삭제됩니다.",
            isPresented: $showingDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(AppStrings.delete, role: .destructive) {
                deleteLocation()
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

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(AppColors.secondaryText)
            Spacer()
            Text(value)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.trailing)
        }
    }

    private func deleteLocation() {
        do {
            try repository.deleteLocation(location)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
