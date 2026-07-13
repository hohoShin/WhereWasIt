import SwiftUI
import SwiftData

@main
@MainActor
struct WhereWasItApp: App {
    private let persistence = PersistenceController.shared
    @State private var authService: AuthService
    @State private var syncEngine: SyncEngine
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let persistence = PersistenceController.shared
        let client = SupabaseClientProvider.client
        let auth = AuthService(client: client)
        let sync = SyncEngine(
            context: persistence.container.mainContext,
            auth: auth,
            client: client
        )
        _authService = State(initialValue: auth)
        _syncEngine = State(initialValue: sync)

        // 로컬 저장 성공 시에만 push가 예약되도록 Repository에 트리거 연결
        persistence.attachSyncTrigger { sync.scheduleSync() }
    }

    var body: some Scene {
        WindowGroup {
            InventoryHomeView(
                repository: persistence.repository,
                authService: authService,
                syncEngine: syncEngine
            )
            // DatePicker 등 SwiftUI 내장 컨트롤도 기기 언어와 무관하게 한국어로 표기
            .environment(\.locale, Locale(identifier: "ko_KR"))
        }
        .modelContainer(persistence.container)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                syncEngine.scheduleSync()
            }
        }
    }
}
