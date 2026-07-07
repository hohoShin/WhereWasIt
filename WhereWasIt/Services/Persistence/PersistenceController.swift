import Foundation
import SwiftData

/// ModelContainer 설정 및 앱 전역 영속성 진입점
@MainActor
final class PersistenceController {
    static let shared = PersistenceController()

    let container: ModelContainer

    private lazy var concreteRepository = SwiftDataInventoryRepository(
        context: container.mainContext
    )

    /// mainContext 기반 Repository (View/ViewModel에 주입)
    lazy var repository: InventoryRepository = concreteRepository

    /// 로컬 변경 발생 시 호출될 콜백 연결 (SyncEngine의 debounce push 트리거)
    func attachSyncTrigger(_ trigger: @escaping () -> Void) {
        concreteRepository.onLocalChange = trigger
    }

    init(inMemory: Bool = false) {
        let schema = Schema([Item.self, Location.self, Container.self, PendingDeletion.self])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("ModelContainer 초기화 실패: \(error)")
        }
        // Repository의 명시적 save만이 유일한 커밋 경로가 되도록 autosave 비활성화
        // → 저장 실패 시 rollback으로 "로컬 커밋 성공분만 동기화" 보장이 유지됨
        container.mainContext.autosaveEnabled = false
    }

    /// SwiftUI Preview용 인메모리 컨테이너
    static func preview() -> PersistenceController {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.mainContext

        let livingRoom = Location(name: "거실")
        let bedroom = Location(name: "안방")
        context.insert(livingRoom)
        context.insert(bedroom)

        let tvDrawer = Container(name: "TV장 왼쪽 서랍", location: livingRoom)
        context.insert(tvDrawer)

        let item = Item(
            name: "드라이버 세트",
            location: livingRoom,
            container: tvDrawer,
            itemDescription: "십자/일자 겸용",
            category: "공구",
            tags: ["공구", "수리"]
        )
        context.insert(item)
        // autosave가 꺼져 있으므로 프리뷰 데이터도 명시적으로 저장
        try? context.save()

        return controller
    }
}
