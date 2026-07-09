import SwiftUI
import SwiftData

/// 위치 관리 — 추가/이름 수정/삭제, 수납공간으로 이동
struct LocationListView: View {
    private let repository: InventoryRepository
    @State private var viewModel: LocationViewModel

    // 목록/물건 갯수는 @Query로 구독해 context 저장 시 즉시 갱신되도록 한다.
    @Query(sort: \Location.createdAt, order: .forward) private var locations: [Location]

    @State private var showingAddAlert = false
    @State private var renameTarget: Location?
    @State private var deleteTarget: Location?
    @State private var nameInput = ""

    init(repository: InventoryRepository) {
        self.repository = repository
        _viewModel = State(initialValue: LocationViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            Group {
                if locations.isEmpty {
                    EmptyStateView(
                        systemImage: "map",
                        title: AppStrings.emptyLocationsTitle,
                        message: AppStrings.emptyLocationsMessage
                    )
                } else {
                    locationList
                }
            }
            .navigationTitle(AppStrings.tabLocations)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        nameInput = ""
                        showingAddAlert = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(AppStrings.newLocation)
                }
            }
            // 추가
            .alert(AppStrings.newLocation, isPresented: $showingAddAlert) {
                TextField(AppStrings.locationNamePlaceholder, text: $nameInput)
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
                TextField(AppStrings.locationNamePlaceholder, text: $nameInput)
                Button(AppStrings.save) {
                    if let renameTarget {
                        viewModel.rename(renameTarget, to: nameInput)
                    }
                }
                Button(AppStrings.cancel, role: .cancel) {}
            }
            // 삭제 확인 (하위 수납공간/물건 함께 삭제 경고)
            .confirmationDialog(
                "'\(deleteTarget?.name ?? "")' 위치를 삭제할까요?\n속한 수납공간과 물건도 함께 삭제됩니다.",
                isPresented: Binding(
                    get: { deleteTarget != nil },
                    set: { if !$0 { deleteTarget = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button(AppStrings.delete, role: .destructive) {
                    if let deleteTarget {
                        viewModel.delete(deleteTarget)
                    }
                }
            }
        }
    }

    private var locationList: some View {
        List {
            ForEach(locations) { location in
                NavigationLink {
                    LocationDetailView(repository: repository, location: location)
                } label: {
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text(location.name)
                            .font(.headline)
                        Text("\(AppStrings.container) \(location.containers.count) · \(AppStrings.tabItems) \(location.items.count)")
                            .font(.caption)
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    .padding(.vertical, AppSpacing.xs)
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        deleteTarget = location
                    } label: {
                        Label(AppStrings.delete, systemImage: "trash")
                    }
                    Button {
                        nameInput = location.name
                        renameTarget = location
                    } label: {
                        Label(AppStrings.edit, systemImage: "pencil")
                    }
                    .tint(AppColors.accent)
                }
            }
        }
    }
}
