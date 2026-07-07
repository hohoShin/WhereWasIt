import SwiftUI

/// 물건 목록 — 검색 + 필터 + 정렬
struct ItemListView: View {
    private let repository: InventoryRepository
    @State private var viewModel: ItemListViewModel
    @State private var showingAddSheet = false

    init(repository: InventoryRepository) {
        self.repository = repository
        _viewModel = State(initialValue: ItemListViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                LocationChipList(
                    locations: viewModel.locations,
                    selectedLocation: Binding(
                        get: { viewModel.selectedLocation },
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
                ItemDetailView(repository: repository, item: item) {
                    viewModel.load()
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                ItemEditView(repository: repository) {
                    viewModel.load()
                }
            }
            .onAppear { viewModel.load() }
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
        if viewModel.items.isEmpty {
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
                ForEach(viewModel.items) { item in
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

            if !viewModel.categories.isEmpty {
                Menu(AppStrings.itemCategory) {
                    Button(AppStrings.allCategories) {
                        viewModel.setCategory(nil)
                    }
                    ForEach(viewModel.categories, id: \.self) { category in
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
