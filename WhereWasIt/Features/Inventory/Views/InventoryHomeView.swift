import SwiftUI

/// 앱 진입점 — 물건 / 위치 / 설정 탭
struct InventoryHomeView: View {
    let repository: InventoryRepository
    let authService: AuthService
    let syncEngine: SyncEngine
    let notificationScheduler: NotificationScheduler

    /// 첫 실행 시에만 온보딩 가이드 표시 (닫으면 true로 고정)
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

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

            SettingsView(
                authService: authService,
                syncEngine: syncEngine,
                notificationScheduler: notificationScheduler,
                repository: repository
            )
                .tabItem {
                    Label(AppStrings.tabSettings, systemImage: "gearshape.fill")
                }
        }
        .tint(AppColors.accent)
        .fullScreenCover(
            isPresented: Binding(
                get: { !hasSeenOnboarding },
                set: { hasSeenOnboarding = !$0 }
            )
        ) {
            OnboardingView()
        }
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
    let notificationScheduler = NotificationScheduler(context: persistence.container.mainContext)
    return InventoryHomeView(
        repository: persistence.repository,
        authService: authService,
        syncEngine: syncEngine,
        notificationScheduler: notificationScheduler
    )
    .modelContainer(persistence.container)
}
