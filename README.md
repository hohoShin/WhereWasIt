# WhereWasIt (어디떠라)

> **상태:** 미출시 개인 프로젝트입니다. 학습과 포트폴리오 목적으로 공개합니다. 라이선스는 [MIT](LICENSE)입니다.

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

## 동기화 설정 (v1.2 Phase A — 선택)

동기화 없이도 앱은 로컬 온리로 완전히 동작합니다. 기기 간 동기화를 켜려면:

1. **Supabase 프로젝트 생성** — [supabase.com](https://supabase.com) 에서 새 프로젝트 생성
2. **스키마 적용** — SQL Editor에 [supabase/migrations/20260707000001_initial_sync_schema.sql](supabase/migrations/20260707000001_initial_sync_schema.sql) 내용 붙여넣고 실행
3. **Apple 로그인 설정** — Dashboard > Authentication > Providers > Apple 활성화, 앱 Bundle ID(`com.whshin.wherewasit`) 등록. Xcode에서는 Signing & Capabilities에 "Sign in with Apple" 추가 (유료 개발자 계정 필요)
4. **접속 정보 파일 생성** — `WhereWasIt/Resources/SupabaseConfig.example.plist`를 같은 폴더에 `SupabaseConfig.plist`로 복사하고 Dashboard > Settings > API Keys의 URL과 **Publishable key**(`sb_publishable_...`, legacy anon key도 가능) 입력 (git에 커밋되지 않음). `sb_secret_` 키는 절대 사용 금지
5. `xcodegen generate` 재실행 후 빌드 → 설정 탭에서 Apple로 로그인

동기화 동작: 오프라인 우선(SwiftData가 원본) · 로컬 저장 성공분만 push · `updated_at` 커서 pull · 충돌은 최신 수정 승리(LWW) · 삭제는 soft delete로 전파 · 사진은 Storage `item-photos` 버킷.

## 구현 범위

**MVP (M0~M4) — 완료**

- [x] M0: 프로젝트 구조, XcodeGen 설정
- [x] M1: SwiftData 모델 & Repository 계층
- [x] M2: Location / Container 관리 화면 (추가·이름 수정·삭제·스와이프 액션)
- [x] M3: Item CRUD + 사진 (PhotosPicker)
- [x] M4: 검색(.searchable) & 필터(위치 칩·카테고리·정렬)
- [ ] M5: QA & 폴리싱 — 실기기/시뮬레이터 검증 필요
- [ ] M6: 배포 준비

**v1.2 Phase A (Supabase 동기화) — 코드 완료, 실기기 검증 필요**

- [x] 동기화 스키마 + RLS + Storage 정책 SQL
- [x] Sign in with Apple (supabase-swift `signInWithIdToken` + nonce)
- [x] SwiftData 동기화 메타 필드(`updatedAt`/`needsSync`) + 톰스톤(`PendingDeletion`)
- [x] SyncEngine (push/pull, LWW, soft delete, 사진 Storage)
- [x] 설정 탭 (로그인/로그아웃/수동 동기화)
- [ ] 실기기 2대 왕복 동기화 QA / 기존 데이터 마이그레이션 검증

Phase B(MCP 서버)는 [wherewasit-mcp](https://github.com/hohoShin/wherewasit-mcp) 레포, 전체 계획은 [docs/v1.2-implementation-plan.md](docs/v1.2-implementation-plan.md) 참고.
