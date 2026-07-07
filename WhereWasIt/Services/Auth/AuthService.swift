import Foundation
import Observation
import AuthenticationServices
import CryptoKit
import Supabase

/// Sign in with Apple + Supabase Auth 세션 관리
@Observable
@MainActor
final class AuthService {
    private let client: SupabaseClient?
    /// Apple 요청에는 SHA256 해시를, Supabase에는 원문을 전달하는 nonce
    private var currentRawNonce: String?

    private(set) var userID: UUID?
    private(set) var userEmail: String?
    var errorMessage: String?

    /// SupabaseConfig.plist가 있어 동기화 기능 사용 가능 여부
    var isConfigured: Bool { client != nil }
    var isSignedIn: Bool { userID != nil }

    init(client: SupabaseClient?) {
        self.client = client
        // SDK가 Keychain에 보관한 기존 세션 복원 (자동 갱신은 AuthClient가 처리)
        if let session = client?.auth.currentSession {
            userID = session.user.id
            userEmail = session.user.email
        }
    }

    /// SignInWithAppleButton의 request 구성 단계에서 호출
    func prepareSignInRequest(_ request: ASAuthorizationAppleIDRequest) {
        let rawNonce = Self.randomNonceString()
        currentRawNonce = rawNonce
        request.requestedScopes = [.email]
        request.nonce = Self.sha256(rawNonce)
    }

    /// SignInWithAppleButton의 onCompletion에서 호출
    func handleSignInResult(_ result: Result<ASAuthorization, Error>) async {
        guard let client else { return }
        do {
            let authorization = try result.get()
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let idToken = String(data: tokenData, encoding: .utf8)
            else {
                errorMessage = AppStrings.authCredentialError
                return
            }

            let session = try await client.auth.signInWithIdToken(
                credentials: OpenIDConnectCredentials(
                    provider: .apple,
                    idToken: idToken,
                    nonce: currentRawNonce
                )
            )
            userID = session.user.id
            userEmail = session.user.email
            errorMessage = nil
        } catch let error as ASAuthorizationError where error.code == .canceled {
            // 사용자가 로그인 시트를 닫음 — 에러 아님
        } catch {
            errorMessage = error.localizedDescription
            AppLogger.ui.error("Apple 로그인 실패: \(error.localizedDescription)")
        }
    }

    func signOut() async {
        guard let client else { return }
        do {
            try await client.auth.signOut()
        } catch {
            // 네트워크 오류여도 로컬 세션은 정리된 것으로 간주하고 진행
            AppLogger.ui.error("로그아웃 오류: \(error.localizedDescription)")
        }
        userID = nil
        userEmail = nil
    }

    // MARK: - Nonce 헬퍼

    private static func randomNonceString(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._")
        var bytes = [UInt8](repeating: 0, count: length)
        let status = SecRandomCopyBytes(kSecRandomDefault, length, &bytes)
        precondition(status == errSecSuccess, "nonce 생성 실패")
        return String(bytes.map { charset[Int($0) % charset.count] })
    }

    private static func sha256(_ input: String) -> String {
        let hashed = SHA256.hash(data: Data(input.utf8))
        return hashed.map { String(format: "%02x", $0) }.joined()
    }
}
