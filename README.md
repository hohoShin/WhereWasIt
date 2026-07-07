# WhereWasIt (어디떠라)

집 안 물건 위치 기록 앱 — Home Inventory & Item Locator (iOS 17+, SwiftUI + SwiftData)

전체 기획은 [wherewasit_ios_plan.md](wherewasit_ios_plan.md) 참고.

## 프로젝트 열기 (Mac)

`.xcodeproj`는 저장소에 포함하지 않고 [XcodeGen](https://github.com/yonaskolb/XcodeGen)으로 생성합니다.

```bash
brew install xcodegen
cd WhereWasIt   # 저장소 루트
xcodegen generate
open WhereWasIt.xcodeproj
```

- 최소 지원 버전: iOS 17.0
- Bundle ID: `com.whshin.wherewasit` (`project.yml`에서 변경 가능)
- 서명: Xcode에서 본인 팀으로 Signing & Capabilities 설정 필요

## 아키텍처

3계층 (Presentation / Domain / Data) + MVVM + Repository 패턴

```
Views (SwiftUI)
  └─ ViewModels (@Observable)
       └─ UseCases (Add/Get/Update/DeleteItem)
            └─ InventoryRepository (protocol)
                 └─ SwiftDataInventoryRepository (ModelContext)
                      └─ SwiftData @Model (Item / Location / Container)
```

- **모델 계층**: `Location`(위치) ─cascade→ `Container`(수납공간) ─nullify→ `Item`(물건)
- **사진**: `PhotoFileStore`가 문서 디렉토리 `Photos/`에 JPEG 저장, DB에는 상대 경로만 기록
- **검색**: 이름/메모는 `#Predicate`, 태그는 메모리 필터 (SwiftData의 `[String]` 컬렉션 predicate 제약 회피)
- **DI**: `PersistenceController.shared`가 `ModelContainer`와 Repository를 생성해 View에 주입

## 구현 범위 (MVP, 마일스톤 M0~M4)

- [x] M0: 프로젝트 구조, XcodeGen 설정
- [x] M1: SwiftData 모델 & Repository 계층
- [x] M2: Location / Container 관리 화면 (추가·이름 수정·삭제·스와이프 액션)
- [x] M3: Item CRUD + 사진 (PhotosPicker)
- [x] M4: 검색(.searchable) & 필터(위치 칩·카테고리·정렬)
- [ ] M5: QA & 폴리싱 — 실기기/시뮬레이터 검증 필요
- [ ] M6: 배포 준비

v1.1+ 확장(OCR, 바코드, CloudKit, MCP 서버 등)은 계획 문서 2-3장, 9장 참고.
