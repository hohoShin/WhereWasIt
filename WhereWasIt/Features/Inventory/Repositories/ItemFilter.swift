import Foundation

/// Item 목록에 검색/필터/정렬을 적용하는 순수 함수.
/// Repository(fetch 후)와 @Query 기반 View가 동일한 규칙을 공유하도록 한 곳에 둔다.
enum ItemFilter {
    @MainActor
    static func apply(_ items: [Item], query: ItemQuery) -> [Item] {
        var result = items

        // 텍스트 검색: 이름 / 메모 / 태그 부분 일치
        let text = query.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty {
            result = result.filter { item in
                item.name.localizedStandardContains(text)
                    || (item.itemDescription ?? "").localizedStandardContains(text)
                    || item.tags.contains { $0.localizedStandardContains(text) }
            }
        }

        if let locationID = query.locationID {
            result = result.filter { $0.location?.id == locationID }
        }
        if let containerID = query.containerID {
            result = result.filter { $0.container?.id == containerID }
        }
        if let category = query.category {
            result = result.filter { $0.category == category }
        }
        if let tag = query.tag {
            result = result.filter { $0.tags.contains(tag) }
        }

        switch query.sort {
        case .recentFirst:
            result.sort { $0.createdAt > $1.createdAt }
        case .nameAscending:
            result.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        return result
    }
}
