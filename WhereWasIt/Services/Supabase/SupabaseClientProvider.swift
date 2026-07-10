import Foundation
import Supabase

/// SupabaseConfig.plist에서 접속 정보를 읽어 클라이언트 생성
/// 파일이 없으면 nil — 앱은 로컬 온리 모드로 동작 (동기화 비활성)
enum SupabaseClientProvider {
    static let client: SupabaseClient? = {
        guard let url = Bundle.main.url(forResource: "SupabaseConfig", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let dict = try? PropertyListSerialization.propertyList(
                  from: data, format: nil
              ) as? [String: String],
              let urlString = dict["SUPABASE_URL"],
              let anonKey = dict["SUPABASE_ANON_KEY"],
              let supabaseURL = URL(string: urlString),
              !anonKey.isEmpty
        else {
            AppLogger.persistence.info("SupabaseConfig.plist 없음 — 로컬 온리 모드")
            return nil
        }
        return SupabaseClient(supabaseURL: supabaseURL, supabaseKey: anonKey)
    }()
}
