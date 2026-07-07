import SwiftUI

/// 앱 진입점 — 물건 / 위치 탭
struct InventoryHomeView: View {
    let repository: InventoryRepository

    var body: some View {
        TabView {
            ItemListView(repository: repository)
                .tabItem {
                    Label(AppStrings.tabItems, systemImage: "shippingbox.fill")
                }

            LocationListView(repository: repository)
                .tabItem {
                    Label(AppStrings.tabLocations, systemImage: "map.fill")
                }
        }
        .tint(AppColors.accent)
    }
}

#Preview {
    let persistence = PersistenceController.preview()
    return InventoryHomeView(repository: persistence.repository)
        .modelContainer(persistence.container)
}
