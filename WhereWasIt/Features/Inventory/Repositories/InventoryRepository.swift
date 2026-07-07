import Foundation

/// Item 목록 조회 조건
struct ItemQuery {
    enum Sort {
        case recentFirst
        case nameAscending
    }

    var searchText: String = ""
    var locationID: UUID?
    var containerID: UUID?
    var category: String?
    var tag: String?
    var sort: Sort = .recentFirst
}

/// 인벤토리 데이터 접근 추상화 (Data 계층 구현체 교체 가능)
@MainActor
protocol InventoryRepository {
    // MARK: Item
    func fetchItems(query: ItemQuery) throws -> [Item]
    func addItem(_ item: Item) throws
    func deleteItem(_ item: Item) throws
    /// 수정된 @Model 객체 변경분 저장
    func saveChanges() throws

    // MARK: Location
    func fetchLocations() throws -> [Location]
    func addLocation(name: String) throws -> Location
    func deleteLocation(_ location: Location) throws

    // MARK: Container
    func fetchContainers(in location: Location?) throws -> [Container]
    func addContainer(name: String, location: Location) throws -> Container
    func deleteContainer(_ container: Container) throws

    // MARK: 필터 보조
    func fetchCategories() throws -> [String]
}
