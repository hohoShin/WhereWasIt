import Foundation
import UIKit

/// 물건 사진을 문서 디렉토리에 저장하고 상대 경로로 관리
struct PhotoFileStore {
    private static let directoryName = "Photos"

    private static var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private static var photosDirectoryURL: URL {
        documentsURL.appendingPathComponent(directoryName, isDirectory: true)
    }

    /// JPEG로 저장하고 문서 디렉토리 기준 상대 경로 반환 (예: "Photos/UUID.jpg")
    static func save(imageData: Data) throws -> String {
        let directory = photosDirectoryURL
        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        let fileName = "\(UUID().uuidString).jpg"
        let fileURL = directory.appendingPathComponent(fileName)

        // 용량 절약을 위해 JPEG 재인코딩 (실패 시 원본 그대로 저장)
        let dataToWrite: Data
        if let image = UIImage(data: imageData),
           let jpeg = image.jpegData(compressionQuality: 0.8) {
            dataToWrite = jpeg
        } else {
            dataToWrite = imageData
        }

        try dataToWrite.write(to: fileURL, options: .atomic)
        return "\(directoryName)/\(fileName)"
    }

    /// JPEG 재인코딩 + 디스크 쓰기를 백그라운드에서 수행 (메인 스레드 UI 끊김 방지)
    static func saveInBackground(imageData: Data) async throws -> String {
        try await Task.detached(priority: .userInitiated) {
            try save(imageData: imageData)
        }.value
    }

    /// 상대 경로로부터 이미지 로드
    static func loadImage(relativePath: String) -> UIImage? {
        guard let data = loadData(relativePath: relativePath) else { return nil }
        return UIImage(data: data)
    }

    /// 상대 경로로부터 원본 데이터 로드 (동기화 업로드용)
    static func loadData(relativePath: String) -> Data? {
        try? Data(contentsOf: documentsURL.appendingPathComponent(relativePath))
    }

    /// 상대 경로에 파일 존재 여부
    static func exists(relativePath: String) -> Bool {
        FileManager.default.fileExists(
            atPath: documentsURL.appendingPathComponent(relativePath).path
        )
    }

    /// 지정된 상대 경로 그대로 데이터 기록 (동기화 다운로드용 — 경로를 원격과 일치시킴)
    static func write(data: Data, relativePath: String) throws {
        let fileURL = documentsURL.appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: fileURL, options: .atomic)
    }

    /// 상대 경로 파일 삭제 (없으면 무시)
    static func delete(relativePath: String) {
        let fileURL = documentsURL.appendingPathComponent(relativePath)
        do {
            try FileManager.default.removeItem(at: fileURL)
        } catch {
            AppLogger.photo.debug("사진 삭제 생략: \(error.localizedDescription)")
        }
    }
}
