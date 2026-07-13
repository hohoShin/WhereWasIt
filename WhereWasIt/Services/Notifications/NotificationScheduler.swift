import Foundation
import Observation
import SwiftData
import UserNotifications

/// 유통기한·보증기한 로컬 알림 스케줄러
/// - 프리셋/활성 여부는 UserDefaults 저장(로컬 전용, 동기화 안 함)
/// - 매 refresh마다 전체 아이템을 재조회해 후보 발사 시각을 계산하고, 가장 이른
///   60개만 스케줄 (iOS pending 알림 64개 상한에서 여유분 4개)
@MainActor
@Observable
final class NotificationScheduler {
    /// 대상 날짜 필드
    private enum Field {
        case expires
        case warranty
    }

    private enum DefaultsKey {
        static let enabled = "notification.enabled"
        static let presets = "notification.presets"
    }

    /// 설정 화면에서 선택 가능한 D-오프셋 (D-7 ~ D-0)
    static let availableOffsets = [7, 3, 1, 0]
    private static let defaultPresets = [3, 0]
    /// iOS pending 알림 상한(64)에서 여유분을 둔 스케줄 개수
    private static let maxScheduled = 60

    private let context: ModelContext
    private let center = UNUserNotificationCenter.current()

    /// 알림 활성 여부 (기본 false) — 값 변경 시 자동 저장
    var isEnabled: Bool {
        didSet { UserDefaults.standard.set(isEnabled, forKey: DefaultsKey.enabled) }
    }

    /// 활성 D-오프셋 프리셋 (기본 [3, 0]) — 값 변경 시 자동 저장
    var presets: [Int] {
        didSet { UserDefaults.standard.set(presets, forKey: DefaultsKey.presets) }
    }

    private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    init(context: ModelContext) {
        self.context = context
        let defaults = UserDefaults.standard
        self.isEnabled = defaults.bool(forKey: DefaultsKey.enabled)
        self.presets = (defaults.array(forKey: DefaultsKey.presets) as? [Int]) ?? Self.defaultPresets
    }

    /// 현재 알림 권한 상태 조회 (Settings 진입/포그라운드 복귀 시 호출)
    func refreshAuthorizationStatus() async {
        authorizationStatus = await center.notificationSettings().authorizationStatus
    }

    /// 최초 활성화 시점에만 호출 — 무단 권한 요청 금지
    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            AppLogger.notifications.error("알림 권한 요청 실패: \(error.localizedDescription)")
            await refreshAuthorizationStatus()
            return false
        }
    }

    /// 전량 재빌드 — 아이템의 (필드 × 프리셋) 후보 발사 시각을 계산해 과거 시각은
    /// 제외하고, 가장 이른 60개만 스케줄한다. 증분 관리 대신 매번
    /// `removeAllPendingNotificationRequests` 후 일괄 재등록 (단순·결정적)
    func refresh() async {
        guard isEnabled, !presets.isEmpty else {
            center.removeAllPendingNotificationRequests()
            return
        }

        let items = (try? context.fetch(FetchDescriptor<Item>())) ?? []
        let now = Date.now
        let activePresets = presets

        var candidates: [(identifier: String, fireDate: Date, content: UNNotificationContent)] = []
        for item in items {
            for field in [Field.expires, Field.warranty] {
                guard let storedDate = field == .expires ? item.expiresAt : item.warrantyExpiresAt else {
                    continue
                }
                for offset in activePresets {
                    guard let fireDate = Self.fireDate(forStoredDate: storedDate, offsetDays: offset),
                          fireDate > now else { continue }
                    candidates.append((
                        Self.identifier(itemID: item.id, field: field, offset: offset),
                        fireDate,
                        Self.makeContent(item: item, field: field, offset: offset)
                    ))
                }
            }
        }

        candidates.sort { $0.fireDate < $1.fireDate }
        let survivors = candidates.prefix(Self.maxScheduled)

        center.removeAllPendingNotificationRequests()
        for candidate in survivors {
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: candidate.fireDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: candidate.identifier,
                content: candidate.content,
                trigger: trigger
            )
            do {
                try await center.add(request)
            } catch {
                AppLogger.notifications.error("알림 등록 실패(\(candidate.identifier)): \(error.localizedDescription)")
            }
        }
    }

    /// 저장된 날짜(자정 정규화)의 D-N일 09:00 로컬 시각
    private static func fireDate(forStoredDate storedDate: Date, offsetDays: Int) -> Date? {
        let calendar = Calendar.current
        guard let targetDay = calendar.date(
            byAdding: .day, value: -offsetDays, to: storedDate.startOfDayLocal
        ) else { return nil }
        var components = calendar.dateComponents([.year, .month, .day], from: targetDay)
        components.hour = 9
        components.minute = 0
        components.second = 0
        return calendar.date(from: components)
    }

    /// 결정적 식별자 — 개별 취소/재등록 및 향후 딥링크(v1.1.2)에서 재사용 가능
    private static func identifier(itemID: UUID, field: Field, offset: Int) -> String {
        let fieldKey = field == .expires ? "expires" : "warranty"
        return "expiry.\(itemID.uuidString).\(fieldKey).\(offset)"
    }

    private static func makeContent(item: Item, field: Field, offset: Int) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = switch field {
        case .expires: AppStrings.expiryNotificationBody(name: item.name, daysLeft: offset)
        case .warranty: AppStrings.warrantyNotificationBody(name: item.name, daysLeft: offset)
        }
        content.subtitle = item.locationPath
        content.sound = .default
        return content
    }
}
