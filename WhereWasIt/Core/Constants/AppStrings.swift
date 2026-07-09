import Foundation

/// 앱 전역 문자열 상수 (다국어 전환 시 Localizable.xcstrings로 이관)
enum AppStrings {
    // 공통
    static let appName = "어디떠라"
    static let save = "저장"
    static let cancel = "취소"
    static let delete = "삭제"
    static let edit = "수정"
    static let add = "추가"
    static let done = "완료"

    // 탭
    static let tabItems = "물건"
    static let tabLocations = "위치"

    // Item
    static let itemName = "이름"
    static let itemNamePlaceholder = "물건 이름 (필수)"
    static let itemDescription = "메모"
    static let itemCategory = "카테고리"
    static let itemTags = "태그"
    static let itemTagsPlaceholder = "태그 (쉼표로 구분)"
    static let itemPurchasedAt = "구매일"
    static let itemPrice = "구매 가격"
    static let itemPhoto = "사진"
    static let newItem = "물건 등록"
    static let editItem = "물건 수정"
    static let searchPrompt = "이름, 태그, 메모 검색"
    static let noLocation = "위치 미지정"

    // Location / Container
    static let location = "위치"
    static let container = "수납공간"
    static let selectLocation = "위치 선택"
    static let selectContainer = "수납공간 선택"
    static let newLocation = "위치 추가"
    static let editLocation = "위치 수정"
    static let locationName = "위치 이름"
    static let newContainer = "수납공간 추가"
    static let locationNamePlaceholder = "예: 거실, 안방, 주방"
    static let containerNamePlaceholder = "예: TV장 서랍1, 침대 밑 박스"
    static let none = "없음"

    // 필터 / 정렬
    static let filter = "필터"
    static let sortRecent = "최근 추가 순"
    static let sortName = "이름 순"
    static let allCategories = "전체 카테고리"
    static let clearFilter = "필터 초기화"

    // 빈 상태
    static let emptyItemsTitle = "등록된 물건이 없어요"
    static let emptyItemsMessage = "+ 버튼을 눌러 첫 물건을 등록해 보세요."
    static let emptySearchTitle = "검색 결과가 없어요"
    static let emptySearchMessage = "다른 키워드로 검색해 보세요."
    static let emptyLocationsTitle = "등록된 위치가 없어요"
    static let emptyLocationsMessage = "거실, 안방처럼 물건을 보관하는 공간을 먼저 추가해 보세요."
    static let emptyContainersTitle = "수납공간이 없어요"
    static let emptyContainersMessage = "서랍, 박스 같은 수납 단위를 추가해 보세요."

    // 검증
    static let validationNameRequired = "이름을 입력해 주세요."
    static let validationLocationRequired = "위치를 선택해 주세요."

    // 기본 카테고리
    static let defaultCategories = ["전자제품", "의류", "서류", "주방용품", "공구", "약/건강", "기타"]
}
