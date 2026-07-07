import Foundation
import SwiftData

/// ModelContainer 설정 및 앱 전역 영속성 진입점
@MainActor
final class PersistenceController {
    static let shared = PersistenceController()

    let container: ModelContainer

    /// mainContext 기반 Repository (View/ViewModel에 주입)
    lazy var repository: InventoryRepository = SwiftDataInventoryRepository(
        context: container.mainContext
    )

    init(inMemory: Bool = false) {
        let schema = Schema([Item.self, Location.self, Container.self])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("ModelContainer 초기화 실패: \(error)")
        }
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

        return controller
    }
}
