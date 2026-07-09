import SwiftUI
import SwiftData

/// 물건 목록 — 검색 + 필터 + 정렬
struct ItemListView: View {
    private let repository: InventoryRepository
    @State private var viewModel: ItemListViewModel
    @State private var showingAddSheet = false

    // 목록/위치는 @Query로 구독 — context 저장 시 즉시 갱신되고, 탭 간 변경도 라이브로 반영된다.
    @Query(sort: [SortDescriptor(\Item.createdAt, order: .reverse)]) private var allItems: [Item]
    @Query(sort: \Location.createdAt, order: .forward) private var allLocations: [Location]

    init(repository: InventoryRepository) {
        self.repository = repository
        _viewModel = State(initialValue: ItemListViewModel(repository: repository))
    }

    /// 현재 필터/검색/정렬을 적용한 표시용 목록
    private var items: [Item] {
        ItemFilter.apply(allItems, query: viewModel.query)
    }

    /// 등록된 물건에서 파생한 카테고리 목록 (필터 메뉴용)
    private var categories: [String] {
        Set(allItems.compactMap(\.category)).sorted()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                LocationChipList(
                    locations: allLocations,
                    selectedLocationID: Binding(
                        get: { viewModel.selectedLocationID },
                        set: { viewModel.setLocation($0) }
                    )
                )

                content
            }
            .navigationTitle(AppStrings.appName)
            .searchable(
                text: Binding(
                    get: { viewModel.searchText },
                    set: { viewModel.setSearchText($0) }
                ),
                prompt: AppStrings.searchPrompt
            )
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    filterMenu
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(AppStrings.newItem)
                }
            }
            .navigationDestination(for: Item.self) { item in
                ItemDetailView(repository: repository, item: item)
            }
            .sheet(isPresented: $showingAddSheet) {
                ItemEditView(repository: repository)
            }
            .alert(
                viewModel.errorMessage ?? "",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { if !$0 { viewModel.errorMessage = nil } }
                )
            ) {
                Button(AppStrings.done, role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if items.isEmpty {
            if viewModel.isSearching || viewModel.hasActiveFilter {
                EmptyStateView(
                    systemImage: "magnifyingglass",
                    title: AppStrings.emptySearchTitle,
                    message: AppStrings.emptySearchMessage
                )
            } else {
                EmptyStateView(
                    systemImage: "shippingbox",
                    title: AppStrings.emptyItemsTitle,
                    message: AppStrings.emptyItemsMessage
                )
            }
        } else {
            List {
                ForEach(items) { item in
                    NavigationLink(value: item) {
                        ItemCard(item: item)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            viewModel.delete(item)
                        } label: {
                            Label(AppStrings.delete, systemImage: "trash")
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
    }

    private var filterMenu: some View {
        Menu {
            Picker(AppStrings.filter, selection: Binding(
                get: { viewModel.sort },
                set: { viewModel.setSort($0) }
            )) {
                Text(AppStrings.sortRecent).tag(ItemQuery.Sort.recentFirst)
                Text(AppStrings.sortName).tag(ItemQuery.Sort.nameAscending)
            }

            if !categories.isEmpty {
                Menu(AppStrings.itemCategory) {
                    Button(AppStrings.allCategories) {
                        viewModel.setCategory(nil)
                    }
                    ForEach(categories, id: \.self) { category in
                        Button {
                            viewModel.setCategory(category)
                        } label: {
                            if viewModel.selectedCategory == category {
                                Label(category, systemImage: "checkmark")
                            } else {
                                Text(category)
                            }
                        }
                    }
                }
            }

            if viewModel.hasActiveFilter {
                Button(AppStrings.clearFilter, role: .destructive) {
                    viewModel.clearFilters()
                }
            }
        } label: {
            Image(systemName: viewModel.hasActiveFilter
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel(AppStrings.filter)
    }
}
