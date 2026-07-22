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
    static let tabSettings = "설정"

    // 동기화 / 계정
    static let syncSection = "동기화"
    static let accountSection = "계정"
    static let signOut = "로그아웃"
    static let syncNow = "지금 동기화"
    static let syncing = "동기화 중..."
    static let lastSynced = "마지막 동기화"
    static let lastSyncedNever = "아직 없음"
    static let syncSignedOutMessage = "Apple로 로그인하면 기기 간 동기화가 활성화됩니다. 로그인하지 않아도 이 기기에는 모든 데이터가 저장됩니다."
    static let syncNotConfigured = "동기화 서버가 설정되지 않아 로컬 저장만 사용 중입니다. 설정 방법은 README를 참고하세요."
    static let authCredentialError = "Apple 인증 정보를 읽지 못했습니다. 다시 시도해 주세요."
    // 이메일 로그인 (개발/테스트용)
    static let authEmail = "이메일"
    static let authPassword = "비밀번호"
    static let authSignIn = "로그인"
    static let authSignUp = "회원가입"
    static let authKakaoSignIn = "카카오로 로그인"
    static let authEmailSectionFooter = "개발/테스트용 이메일 로그인. Supabase에서 Email provider를 켜야 합니다."
    static let authEmailConfirmationRequired = "확인 메일을 보냈습니다. 이메일 인증 후 로그인해 주세요. (Supabase에서 이메일 확인을 끄면 바로 로그인됩니다.)"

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
    static let itemDueSection = "기한"
    static let itemExpiresAt = "유통기한"
    static let itemWarrantyExpiresAt = "보증기한"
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
    static let editContainer = "수납공간 수정"
    static let locationNamePlaceholder = "예: 거실, 안방, 주방"
    static let containerNamePlaceholder = "예: TV장 서랍1, 침대 밑 박스"
    static let none = "없음"

    // 온보딩 / 도움말
    static let onboardingSkip = "건너뛰기"
    static let onboardingNext = "다음"
    static let onboardingStart = "시작하기"
    static let helpSection = "도움말"
    static let howToUse = "사용법 보기"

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

    // MARK: - 알림
    static let notificationSection = "알림"
    static let notificationEnable = "만료 임박 알림"
    static let notificationPresetsTitle = "알림 시점"
    static let notificationTimeNote = "매일 오전 9시에 발송돼요."
    static let notificationPermissionDenied = "알림 권한이 꺼져 있어요. 설정에서 알림을 허용해 주세요."
    static let notificationOpenSettings = "설정 앱 열기"

    /// D-day 뱃지 표기 (예: "D-3", "오늘", "만료됨")
    static func dDayBadge(daysLeft: Int) -> String {
        if daysLeft > 0 { return "D-\(daysLeft)" }
        if daysLeft == 0 { return "오늘" }
        return "만료됨"
    }

    /// 알림 프리셋 토글 라벨 (예: "당일 (D-0)", "3일 전 (D-3)")
    static func notificationPresetLabel(offsetDays: Int) -> String {
        offsetDays == 0 ? "당일 (D-0)" : "\(offsetDays)일 전 (D-\(offsetDays))"
    }

    /// 유통기한 알림 본문
    static func expiryNotificationBody(name: String, daysLeft: Int) -> String {
        daysLeft == 0
            ? "[\(name)] 유통기한이 오늘까지예요"
            : "[\(name)] 유통기한이 \(daysLeft)일 남았어요"
    }

    /// 보증기한 알림 본문
    static func warrantyNotificationBody(name: String, daysLeft: Int) -> String {
        daysLeft == 0
            ? "[\(name)] 보증기한이 오늘까지예요"
            : "[\(name)] 보증기한이 \(daysLeft)일 남았어요"
    }

    // MARK: - 내보내기
    static let dataSection = "데이터"
    static let exportCSV = "CSV로 내보내기"
    static let exportJSON = "JSON으로 내보내기"
    static let exportEmptyNote = "내보낼 데이터가 없어요."
    static let exportFailed = "내보내기에 실패했어요. 다시 시도해 주세요."

    // MARK: - 바코드
    static let barcodeSection = "바코드"
    static let barcodeScanButton = "스캔"
    static let barcodeFindButton = "바코드로 찾기"
    static let barcodeScanTitle = "바코드 스캔"
    static let barcodeManualPlaceholder = "바코드 번호 직접 입력"
    static let barcodeManualConfirm = "확인"
    static let barcodeScannerUnavailable = "이 기기에서는 바코드 스캔을 사용할 수 없어요.\n(시뮬레이터이거나 지원하지 않는 기기예요)\n바코드 번호를 직접 입력해 주세요."
    static let barcodeMatchListTitle = "일치하는 물건"
    static let barcodeNoMatchTitle = "등록된 물건이 없어요"
    static let barcodeRegisterNewItem = "이 바코드로 새 물건 등록"

    // MARK: - OCR
    static let ocrButton = "사진에서 텍스트 인식"
    static let ocrTitle = "텍스트 인식"
    static let ocrPickPhotoPrompt = "인식할 사진을 선택해 주세요"
    static let ocrPickPhotoButton = "사진 선택"
    static let ocrSourceAttachedPhoto = "첨부된 사진으로 인식"
    static let ocrSourceCamera = "사진 촬영"
    static let ocrSourceLibrary = "보관함에서 선택"
    static let ocrRecognizing = "텍스트를 인식하고 있어요..."
    static let ocrEmptyTitle = "인식된 텍스트가 없어요"
    static let ocrEmptyMessage = "글자가 선명하게 보이도록 밝은 곳에서 가까이 촬영한 사진을 사용해 보세요."
    static let ocrErrorTitle = "텍스트 인식에 실패했어요"
    static let ocrRetry = "다시 시도"
    static let ocrAssignName = "이름으로"
    static let ocrAssignDescription = "설명에 추가"
    static let ocrAssignPrice = "가격으로"
    static let ocrApply = "적용"
    static let ocrPriceCandidateBadge = "가격"
}
