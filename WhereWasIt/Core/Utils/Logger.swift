import Foundation
import os

/// 앱 전역 로거
enum AppLogger {
    static let persistence = Logger(subsystem: "com.whshin.wherewasit", category: "persistence")
    static let ui = Logger(subsystem: "com.whshin.wherewasit", category: "ui")
    static let photo = Logger(subsystem: "com.whshin.wherewasit", category: "photo")
    static let sync = Logger(subsystem: "com.whshin.wherewasit", category: "sync")
    static let notifications = Logger(subsystem: "com.whshin.wherewasit", category: "notifications")
    static let ocr = Logger(subsystem: "com.whshin.wherewasit", category: "ocr")
}
