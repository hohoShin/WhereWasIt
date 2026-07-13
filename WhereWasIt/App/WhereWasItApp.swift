import SwiftUI
import SwiftData
import UserNotifications

@main
@MainActor
struct WhereWasItApp: App {
    private let persistence = PersistenceController.shared
    /// UNUserNotificationCenter.delegate는 weak 참조라 강한 참조를 별도로 들고 있어야 함
    private let notificationPresenter = NotificationPresenter()
    @State private var authService: AuthService
    @State private var syncEngine: SyncEngine
    @State private var notificationScheduler: NotificationScheduler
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
        let notifications = NotificationScheduler(context: persistence.container.mainContext)
        _authService = State(initialValue: auth)
        _syncEngine = State(initialValue: sync)
        _notificationScheduler = State(initialValue: notifications)

        UNUserNotificationCenter.current().delegate = notificationPresenter

        // 로컬 저장 성공 시에만 push가 예약되도록 Repository에 트리거 연결
        // + 알림도 최신 데이터 기준으로 재스케줄
        persistence.attachSyncTrigger {
            sync.scheduleSync()
            Task { await notifications.refresh() }
        }
        // 원격 pull 반영 후(수정/soft delete) 고아 알림 정리 및 재스케줄
        sync.onSyncApplied = {
            Task { await notifications.refresh() }
        }
    }

    var body: some Scene {
        WindowGroup {
            InventoryHomeView(
                repository: persistence.repository,
                authService: authService,
                syncEngine: syncEngine,
                notificationScheduler: notificationScheduler
            )
            // DatePicker 등 SwiftUI 내장 컨트롤도 기기 언어와 무관하게 한국어로 표기
            .environment(\.locale, Locale(identifier: "ko_KR"))
        }
        .modelContainer(persistence.container)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                syncEngine.scheduleSync()
                Task { await notificationScheduler.refresh() }
            }
        }
    }
}

/// 포그라운드 상태에서도 배너+사운드로 알림을 표시 — 탭 라우팅은 하지 않음(딥링크는 v1.1.2로 이연)
private final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
