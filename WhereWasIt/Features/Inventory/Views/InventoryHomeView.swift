import SwiftUI

/// 앱 진입점 — 물건 / 위치 / 설정 탭
struct InventoryHomeView: View {
    let repository: InventoryRepository
    let authService: AuthService
    let syncEngine: SyncEngine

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

            SettingsView(authService: authService, syncEngine: syncEngine)
                .tabItem {
                    Label(AppStrings.tabSettings, systemImage: "gearshape.fill")
                }
        }
        .tint(AppColors.accent)
    }
}

#Preview {
    let persistence = PersistenceController.preview()
    let authService = AuthService(client: nil)
    let syncEngine = SyncEngine(
        context: persistence.container.mainContext,
        auth: authService,
        client: nil
    )
    return InventoryHomeView(
        repository: persistence.repository,
        authService: authService,
        syncEngine: syncEngine
    )
    .modelContainer(persistence.container)
}
