import SwiftUI

/// 특정 위치의 수납공간 관리
struct ContainerListView: View {
    @State private var viewModel: ContainerViewModel

    @State private var showingAddAlert = false
    @State private var renameTarget: Container?
    @State private var nameInput = ""

    init(repository: InventoryRepository, location: Location) {
        _viewModel = State(initialValue: ContainerViewModel(repository: repository, location: location))
    }

    var body: some View {
        Group {
            if viewModel.containers.isEmpty {
                EmptyStateView(
                    systemImage: "archivebox",
                    title: AppStrings.emptyContainersTitle,
                    message: AppStrings.emptyContainersMessage
                )
            } else {
                containerList
            }
        }
        .navigationTitle(viewModel.location.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    nameInput = ""
                    showingAddAlert = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(AppStrings.newContainer)
            }
        }
        .onAppear { viewModel.load() }
        // 추가
        .alert(AppStrings.newContainer, isPresented: $showingAddAlert) {
            TextField(AppStrings.containerNamePlaceholder, text: $nameInput)
            Button(AppStrings.add) { viewModel.add(name: nameInput) }
            Button(AppStrings.cancel, role: .cancel) {}
        }
        // 이름 수정
        .alert(
            AppStrings.edit,
            isPresented: Binding(
                get: { renameTarget != nil },
                set: { if !$0 { renameTarget = nil } }
            )
        ) {
            TextField(AppStrings.containerNamePlaceholder, text: $nameInput)
            Button(AppStrings.save) {
                if let renameTarget {
                    viewModel.rename(renameTarget, to: nameInput)
                }
            }
            Button(AppStrings.cancel, role: .cancel) {}
        }
    }

    private var containerList: some View {
        List {
            ForEach(viewModel.containers) { container in
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(container.name)
                        .font(.headline)
                    Text("\(AppStrings.tabItems) \(container.items.count)")
                        .font(.caption)
                        .foregroundStyle(AppColors.secondaryText)
                }
                .padding(.vertical, AppSpacing.xs)
                .swipeActions(edge: .trailing) {
                    // Item은 .nullify 규칙이므로 수납공간만 삭제됨
                    Button(role: .destructive) {
                        viewModel.delete(container)
                    } label: {
                        Label(AppStrings.delete, systemImage: "trash")
                    }
                    Button {
                        nameInput = container.name
                        renameTarget = container
                    } label: {
                        Label(AppStrings.edit, systemImage: "pencil")
                    }
                    .tint(AppColors.accent)
                }
            }
        }
    }
}
