import Foundation

/// 앱 UI가 한국어 고정이므로 기기 언어와 무관하게 날짜를 한국어로 표기
extension Date {
    private static let koreanLocale = Locale(identifier: "ko_KR")

    /// 예: 2026년 7월 13일
    var koreanDate: String {
        formatted(Date.FormatStyle(date: .long, time: .omitted, locale: Self.koreanLocale))
    }

    /// 예: 2026년 7월 13일 오후 3:24
    var koreanDateTime: String {
        formatted(Date.FormatStyle(date: .long, time: .shortened, locale: Self.koreanLocale))
    }

    /// 기기 로컬 캘린더 기준 자정 — 유통기한·보증기한은 이 값으로 정규화해 저장
    var startOfDayLocal: Date {
        Calendar.current.startOfDay(for: self)
    }
}
