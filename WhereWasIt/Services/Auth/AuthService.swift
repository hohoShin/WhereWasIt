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
    /// 로그인 수단 (apple / kakao / email 등) — Supabase app_metadata.provider
    private(set) var provider: String?
    var errorMessage: String?

    /// SupabaseConfig.plist가 있어 동기화 기능 사용 가능 여부
    var isConfigured: Bool { client != nil }
    var isSignedIn: Bool { userID != nil }

    init(client: SupabaseClient?) {
        self.client = client
        // SDK가 Keychain에 보관한 기존 세션 복원 (자동 갱신은 AuthClient가 처리)
        if let session = client?.auth.currentSession {
            updateUser(from: session.user)
        }
    }

    /// 세션 사용자 정보를 반영 (로그인 수단 포함)
    private func updateUser(from user: User) {
        userID = user.id
        userEmail = user.email
        provider = user.appMetadata["provider"]?.stringValue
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
            updateUser(from: session.user)
            errorMessage = nil
        } catch let error as ASAuthorizationError where error.code == .canceled {
            // 사용자가 로그인 시트를 닫음 — 에러 아님
        } catch {
            errorMessage = error.localizedDescription
            AppLogger.ui.error("Apple 로그인 실패: \(error.localizedDescription)")
        }
    }

    /// 이메일/비밀번호 로그인 (개발/테스트용 — Apple 엔타이틀먼트 없이 동기화 확인)
    func signIn(email: String, password: String) async {
        guard let client else { return }
        do {
            let session = try await client.auth.signIn(email: email, password: password)
            updateUser(from: session.user)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            AppLogger.ui.error("이메일 로그인 실패: \(error.localizedDescription)")
        }
    }

    /// 이메일/비밀번호 회원가입 (개발/테스트용)
    func signUp(email: String, password: String) async {
        guard let client else { return }
        do {
            let response = try await client.auth.signUp(email: email, password: password)
            if let session = response.session {
                // 이메일 확인이 꺼져 있으면 세션이 바로 발급됨
                updateUser(from: session.user)
                errorMessage = nil
            } else {
                errorMessage = AppStrings.authEmailConfirmationRequired
            }
        } catch {
            errorMessage = error.localizedDescription
            AppLogger.ui.error("이메일 가입 실패: \(error.localizedDescription)")
        }
    }

    // MARK: - 카카오 로그인 (Supabase Kakao OAuth 웹 플로우)

    /// Supabase의 Kakao provider를 통한 OAuth 로그인.
    /// ASWebAuthenticationSession으로 카카오 로그인 페이지를 열고, 콜백 스킴으로 복귀해 세션을 받는다.
    func signInWithKakao() async {
        guard let client else { return }
        do {
            // 카카오 스코프는 Supabase(GoTrue)가 account_email/profile_image/profile_nickname을
            // 기본 요청하며 클라이언트에서 줄일 수 없다 → Kakao 콘솔 동의항목으로 관리
            let session = try await client.auth.signInWithOAuth(
                provider: .kakao,
                redirectTo: URL(string: "wherewasit://login-callback")
            )
            updateUser(from: session.user)
            errorMessage = nil
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            // 사용자가 로그인 창을 닫음 — 에러 아님
        } catch {
            errorMessage = error.localizedDescription
            AppLogger.ui.error("카카오 로그인 실패: \(error.localizedDescription)")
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
        provider = nil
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
