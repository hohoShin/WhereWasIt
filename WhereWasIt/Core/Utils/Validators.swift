import Foundation

enum Validators {
    /// 공백 제거 후 비어있지 않은지 검사
    static func isValidName(_ name: String) -> Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// "태그1, 태그2" 형태 입력을 정규화된 태그 배열로 변환
    static func parseTags(_ raw: String) -> [String] {
        raw.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}
