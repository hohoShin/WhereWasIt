# WhereWasIt 앱 전체 계획 (iOS)

## 0. 프로젝트 개요

- **프로젝트명 (KR)**: 어디떠라 – 집 안 물건 위치 기록 앱
- **앱 이름 (EN)**: WhereWasIt
- **목표**: 집/사무실 안의 모든 물건의 위치를 기록하고, 나중에
  "이거 어디 뒀더라?" 했을 때 빠르게 찾을 수 있게 도와주는
  **Home Inventory & Item Locator** 앱 개발
- **플랫폼**: iOS Native (Swift + SwiftUI)
- **최소 지원 버전**: iOS 17.0+ (SwiftData 사용을 위한 최소 요구사항)
- **1차 릴리즈 범위 (MVP)**: 1인 사용, 로컬(SwiftData) 저장, 기본 검색/필터

> **왜 iOS 17+ 인가?**
> SwiftData는 iOS 17부터 지원됩니다. 더 낮은 버전(iOS 15/16)까지 지원해야 한다면
> SwiftData 대신 Core Data + NSPersistentContainer 조합으로 대체하면 되고,
> 이 문서의 Repository/UseCase 계층 구조는 그대로 재사용할 수 있습니다.

---

## 1. 핵심 컨셉 & 사용자 시나리오

### 1-1. 핵심 컨셉

- 공간(Location)과 수납공간(Container), 물건(Item)을 계층 구조로 관리
- 사진, 태그, 카테고리, 메모를 활용해 나중에 쉽게 검색
- 복잡한 기능보다 **빠른 등록 + 빠른 검색**에 초점
- iOS 네이티브 장점(위젯, 단축어, 스포트라이트 검색, iCloud 동기화) 활용 여지를 열어둠

### 1-2. 대표 사용자 시나리오

1. **첫 실행**
   - 온보딩 → `TabView(.page)` 스타일로 2~3장 소개
   - 기본 Location 예시 생성 제안 (거실, 안방, 주방 등)

2. **물건 등록**
   - `+` 버튼(툴바 또는 플로팅 버튼) 클릭
   - `PhotosPicker` 또는 `AVFoundation` 카메라로 사진 촬영/선택
   - 이름 입력
   - 위치/수납공간 선택 (Picker 또는 커스텀 Sheet)
   - 태그, 카테고리, 메모 입력
   - 저장 (SwiftData `ModelContext.save()`)

3. **물건 찾기**
   - `.searchable()` modifier로 상단 검색바 제공
   - 결과 리스트 표시 (`List` + `NavigationStack`)
   - 상세 화면에서 위치 정보 확인
     (예: 거실 > TV장 > 왼쪽 서랍)

4. **공간 정리**
   - Location/Container 관리 화면
   - 방/수납공간 추가, 이름 수정, 삭제 (스와이프 액션 활용)

---

## 2. 기능 정의

### 2-1. 도메인 모델

- **Location (위치)**: 예: 거실, 안방, 주방, 서재, 창고
- **Container (수납공간)**: Location 내 수납 단위. 예: TV장 서랍1, 침대 밑 박스
- **Item (물건)**: 실제 관리 대상 물건

3단 계층 구조로 관리하며, SwiftData의 `@Relationship`을 활용해
실제 객체 관계로 모델링합니다. (5장 참고)

### 2-2. MVP 필수 기능

#### 1) Item 관리
- Item 생성 / 보기 / 수정 / 삭제 (CRUD)

**필드**
- id (UUID)
- name (필수)
- itemDescription (메모)
- photoPath (로컬 파일 경로, `FileManager` 문서 디렉토리 기준 상대 경로 저장)
- location (필수, `@Relationship`)
- container (옵션, `@Relationship`)
- category (전자제품, 의류, 서류 등)
- tags ([String])
- purchasedAt (구매일, 옵션)
- price (구매 가격, 옵션)
- createdAt (정렬용, 자동 생성)

#### 2) Location 관리
- Location 생성 / 수정 / 삭제
- Location에 속한 Item / Container 개수 확인 (`@Relationship` 역참조로 count 계산)

#### 3) Container 관리
- Container 생성 / 수정 / 삭제
- 특정 Location에 속하도록 설정

#### 4) 검색 & 필터
- **검색**: `#Predicate` 매크로로 이름/태그/메모 텍스트 검색
- **필터링**: Location / Container / Category / Tag 기준
- **정렬**: 최근 추가 순, 이름 순 (`SortDescriptor` 활용)

#### 5) 로컬 저장 (오프라인 모드)
- SwiftData `ModelContainer` 기반 로컬 DB
- 앱 시작 시 `ModelContainer` 초기화, `.modelContainer()` modifier로 환경 주입

### 2-3. 이후 확장 기능 (v1.1+)

- **영수증 OCR**: `Vision` 프레임워크의 `VNRecognizeTextRequest`로 상품명/가격 자동 인식
- **이미지 OCR**: 일련번호/제품명 인식 (`VNRecognizeTextRequest`)
- **바코드 스캔**: `VisionKit`의 `DataScannerViewController`로 이미 등록된 상품 인식 →
  보관 위치(Location/Container) 안내
- 유통기한 / 보증기한 알림 (`UserNotifications` 프레임워크 로컬 알림)
- CSV / JSON 내보내기 (백업) — `ShareLink`로 공유
- **클라우드 동기화**: SwiftData + `CloudKit` 자동 연동 (별도 서버 없이 iCloud 계정 기반)
- 다중 기기 동기화는 CloudKit이 기본 제공하므로, 별도 계정 시스템 없이도
  같은 Apple ID 기기 간 동기화 가능
- Spotlight 검색 연동 (`CoreSpotlight`)으로 시스템 검색에서 물건 찾기
- 홈 화면 위젯(WidgetKit)으로 최근 등록 물건/자주 찾는 물건 표시
- **Supabase 동기화 + MCP 서버**: AI(Claude 등)에게 "○○ 어디 뒀지?"라고
  물어볼 수 있도록 외부 접근 경로 제공 (9장 참고)
- **App Intents 연동**: "시리야, 여권 어디 있어?" 같은 온디바이스 질의 지원
  (MCP와 별개로 서버 없이 동작하는 경로)

---

## 3. 기술 스택 & 아키텍처

### 3-1. 기술 스택

| 영역 | 기술 |
|---|---|
| UI 프레임워크 | SwiftUI |
| 언어 | Swift 5.9+ |
| 로컬 DB | SwiftData (대안: Core Data) |
| 상태 관리 | @Observable 매크로 + @State/@Environment |
| 라우팅 | NavigationStack + NavigationPath |
| 이미지 처리 | PhotosUI (PhotosPicker), AVFoundation, FileManager |
| OCR / 스캔 (확장) | Vision, VisionKit |
| 클라우드 동기화 (확장) | CloudKit (SwiftData 자동 연동) |
| 알림 (확장) | UserNotifications |

### 3-2. 아키텍처 레이어

3계층(Presentation / Domain / Data) 구조로 설계합니다.

- **Presentation**
  - Views (SwiftUI)
  - ViewModels (`@Observable` 클래스)
- **Domain**
  - UseCases (구조체 또는 함수형 서비스)
  - Repository 프로토콜
- **Data**
  - SwiftData `@Model` 클래스
  - Repository 구현체 (`ModelContext` 래핑)

> Apple이 최근 권장하는 "MV(Model-View)" 패턴처럼 ViewModel을 생략하고
> View가 `@Query` + `@Model`을 직접 다루는 방식도 가능하지만,
> 계층 분리(테스트 용이성, UseCase 재사용)를 위해
> MVVM + Repository 패턴을 채택했습니다.

---

## 4. iOS 프로젝트 구조 (Xcode)

```text
WhereWasIt/
  App/
    WhereWasItApp.swift          # @main, ModelContainer 초기화

  Core/
    Theme/
      AppTheme.swift
    Constants/
      AppColors.swift
      AppSpacing.swift
      AppStrings.swift
    Utils/
      Validators.swift
      Logger.swift

  Services/
    Persistence/
      PersistenceController.swift   # ModelContainer/ModelConfiguration 설정
    Scanner/
      BarcodeScannerService.swift   # VisionKit DataScannerViewController 래핑
    OCR/
      ReceiptOCRService.swift       # Vision VNRecognizeTextRequest 래핑
    Backup/
      BackupService.swift           # JSON/CSV export, ShareLink 연동

  Features/
    Inventory/
      Models/
        Item.swift                 # @Model
        Location.swift             # @Model
        Container.swift            # @Model

      Repositories/
        InventoryRepository.swift          # protocol
        SwiftDataInventoryRepository.swift # 구현체

      UseCases/
        AddItemUseCase.swift
        GetItemsUseCase.swift
        DeleteItemUseCase.swift
        UpdateItemUseCase.swift

      ViewModels/
        ItemListViewModel.swift
        ItemFormViewModel.swift
        LocationViewModel.swift
        ContainerViewModel.swift

      Views/
        InventoryHomeView.swift
        ItemListView.swift
        ItemDetailView.swift
        ItemEditView.swift
        LocationListView.swift
        ContainerListView.swift

      Components/
        ItemCard.swift
        ItemPhotoPicker.swift
        LocationChipList.swift
        SearchBarView.swift
        EmptyStateView.swift

  Resources/
    Assets.xcassets
    Localizable.xcstrings          # 다국어 대응 시
```

---

## 5. 데이터 모델 설계 (SwiftData)

`@Model` 매크로를 사용하고, UUID 참조 대신 `@Relationship`으로
실제 객체 관계를 표현합니다.

### 5-1. Location

```swift
import SwiftData

@Model
final class Location {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Container.location)
    var containers: [Container] = []

    @Relationship(deleteRule: .cascade, inverse: \Item.location)
    var items: [Item] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = .now
    }
}
```

### 5-2. Container

```swift
import SwiftData

@Model
final class Container {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date

    var location: Location?

    @Relationship(deleteRule: .nullify, inverse: \Item.container)
    var items: [Item] = []

    init(name: String, location: Location) {
        self.id = UUID()
        self.name = name
        self.createdAt = .now
        self.location = location
    }
}
```

### 5-3. Item

```swift
import SwiftData

@Model
final class Item {
    @Attribute(.unique) var id: UUID
    var name: String
    var itemDescription: String?
    var photoPath: String?
    var category: String?
    var tags: [String]
    var purchasedAt: Date?
    var price: Double?
    var createdAt: Date

    var location: Location?
    var container: Container?

    init(
        name: String,
        location: Location,
        container: Container? = nil,
        itemDescription: String? = nil,
        photoPath: String? = nil,
        category: String? = nil,
        tags: [String] = [],
        purchasedAt: Date? = nil,
        price: Double? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.location = location
        self.container = container
        self.itemDescription = itemDescription
        self.photoPath = photoPath
        self.category = category
        self.tags = tags
        self.purchasedAt = purchasedAt
        self.price = price
        self.createdAt = .now
    }
}
```

> `deleteRule: .cascade`를 Location→Container/Item에 걸어두면
> Location 삭제 시 하위 Container/Item도 함께 정리됩니다.
> Container 삭제 시에는 Item까지 지우면 안 되므로 `.nullify`로 처리했습니다.

---

## 6. 화면 구성 & 플로우

### 주요 화면

1. `InventoryHomeView` — 탭/대시보드 진입점
2. `ItemListView` — `.searchable()` 적용된 검색 + 필터 리스트
3. `ItemDetailView` — 위치 경로(거실 > TV장 > 왼쪽 서랍) 표시
4. `ItemEditView` — 등록/수정 폼 (`PhotosPicker` 포함)
5. `LocationListView` — 위치 관리, 스와이프로 삭제/수정
6. `ContainerListView` — 특정 Location에 속한 Container 관리

네비게이션은 `NavigationStack(path:)` 하나로 통합 관리하여
딥링크(예: 위젯 탭 → 특정 Item 상세)까지 자연스럽게 확장 가능하도록 설계합니다.

---

## 7. 개발 일정 (마일스톤)

- **M0**: Xcode 프로젝트 세팅 (Bundle ID, SwiftData 스키마, 폴더 구조)
- **M1**: SwiftData 모델 & Repository 계층
- **M2**: Location / Container 화면
- **M3**: Item CRUD (사진 포함)
- **M4**: 검색 & 필터 (`.searchable`, `#Predicate`)
- **M5**: QA & 폴리싱
- **M6**: 배포 준비 (App Store Connect, TestFlight)

---

## 8. 개발 원칙

- MVP 우선
- 단일 기능 단위 완성 → 다음 단계
- 계획 없는 기능 추가 금지
- SwiftData 스키마 변경은 초기 단계에서 확정하고, 이후 변경 시 마이그레이션 계획 필수

---

## 9. 확장 아키텍처: 동기화 & AI(MCP) 연동 (v1.2+)

MVP는 로컬 온리(SwiftData)로 완성하고, 이후 아래 순서로 확장합니다.
Repository 계층이 프로토콜로 분리되어 있으므로, 원격 저장소 구현체를
추가해도 UseCase/View 코드는 수정 없이 유지됩니다.

### 9-1. 단계별 확장 로드맵

| 단계 | 내용 | 구성 |
|---|---|---|
| Phase A | Supabase 동기화 | 앱 → Supabase (anon key + RLS) |
| Phase B | 멀티유저 MCP 서버 | AI 클라이언트 → MCP 서버 (OAuth 2.1) → Supabase (사용자 JWT + RLS) |
| Phase C | API 레이어 통합 | 앱도 MCP 서버가 겸하는 API를 경유하도록 전환 (선택) |

### 9-2. Phase A: Supabase 동기화

- **인증**: Supabase Auth + **Sign in with Apple** (iOS 표준, 심사 요건 충족)
- **보안 원칙**
  - 모든 테이블에 RLS(Row Level Security) 필수 활성화
  - 정책 기준: `auth.uid() = user_id` — 본인 데이터만 접근 가능
  - `anon key`는 클라이언트 노출 전제로 사용, `service_role` 키는 절대 앱에 포함 금지
- **동기화 전략**: SwiftData를 로컬 캐시(오프라인 우선)로 유지하고,
  변경분을 Supabase에 push/pull 하는 방식
- **스키마**: items / locations / containers 테이블에 `user_id`, `updated_at` 컬럼 추가

### 9-3. Phase B: MCP 서버 (멀티유저 전제)

원격 MCP 서버를 운영하여, 각 사용자가 Claude 등 AI 클라이언트에서
자신의 물건 위치를 조회할 수 있게 합니다.

- **인증: MCP OAuth 2.1 흐름** (MCP 스펙 표준)
  1. 사용자가 AI 클라이언트(Claude.ai 등)에서 WhereWasIt 커넥터 연결
  2. Sign in with Apple (Supabase Auth) 로그인 페이지로 리다이렉트
  3. 인증 완료 후 해당 사용자에게 스코프된 토큰 발급
  4. 이후 모든 툴 호출은 그 사용자의 권한으로만 실행
- **보안 원칙**
  - `service_role` 키 사용 금지 — MCP 서버는 **사용자 본인의 JWT를
    pass-through** 하여 Supabase 호출
  - 사용자 격리는 애플리케이션 코드가 아닌 **RLS(DB 레벨)** 가 강제
    → 서버 코드에 버그가 있어도 타인 데이터 접근 불가 (심층 방어)
  - 토큰 갱신(refresh), 세션 만료 처리 필수
- **노출 툴 (초안)**
  - `find_item(query)` — 이름/태그/메모 기반 물건 검색, 위치 경로 반환
  - `list_locations()` — 등록된 위치/수납공간 목록
  - `get_item_detail(item_id)` — 상세 정보
  - `add_item(...)` (선택) — 대화로 물건 등록
- **배포**: 다수 사용자 트래픽과 가용성을 고려해
  Cloudflare Workers, Fly.io 등 관리형 인프라 권장
- **사용 예**: "드라이버 어디 뒀지?" → `find_item("드라이버")` →
  "거실 > TV장 > 왼쪽 서랍"

### 9-4. Phase C: API 레이어

멀티유저 MCP 서버는 인증·세션 관리·rate limiting을 수행하는 시점에
사실상 API 레이어의 역할을 겸하게 됩니다. 따라서:

- **MCP 서버를 처음부터 "인증을 갖춘 API 서버"로 설계**하고,
  추후 iOS 앱도 Supabase 직접 호출에서 이 API 경유로 전환할 수 있는
  구조로 준비 (엔드포인트를 MCP 툴과 REST 양쪽으로 노출)
- **API 경유 전환 판단 기준**: 세밀한 비즈니스 로직 검증, 감사 로그,
  DB 스키마 변경의 클라이언트 영향 차단이 필요해지는 시점
- 전환 이후에도 RLS는 유지 — API 레이어와 DB 레벨 격리의 이중 방어
