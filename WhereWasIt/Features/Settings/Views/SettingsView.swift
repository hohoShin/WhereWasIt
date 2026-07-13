import SwiftUI
import AuthenticationServices
import UIKit

/// 설정 — 계정(Sign in with Apple) + 동기화 상태
struct SettingsView: View {
    let authService: AuthService
    let syncEngine: SyncEngine
    let notificationScheduler: NotificationScheduler
    let repository: InventoryRepository

    @State private var email = ""
    @State private var password = ""
    @State private var showingGuide = false
    @State private var shareURL: URL?
    @State private var isShowingShareSheet = false
    @State private var exportErrorMessage: String?

    private var exporter: InventoryExporter { InventoryExporter(repository: repository) }

    var body: some View {
        NavigationStack {
            Form {
                if !authService.isConfigured {
                    Section(AppStrings.syncSection) {
                        Text(AppStrings.syncNotConfigured)
                            .font(.subheadline)
                            .foregroundStyle(AppColors.secondaryText)
                    }
                } else if !authService.isSignedIn {
                    signedOutSection
                } else {
                    accountSection
                    syncSection
                }

                notificationSection

                dataSection

                Section(AppStrings.helpSection) {
                    Button(AppStrings.howToUse) { showingGuide = true }
                }
            }
            .navigationTitle(AppStrings.tabSettings)
            .sheet(isPresented: $showingGuide) {
                OnboardingView()
            }
            .sheet(isPresented: $isShowingShareSheet) {
                if let shareURL {
                    ShareSheet(activityItems: [shareURL])
                }
            }
            .onAppear {
                Task { await notificationScheduler.refreshAuthorizationStatus() }
            }
            .alert(
                authService.errorMessage ?? "",
                isPresented: Binding(
                    get: { authService.errorMessage != nil },
                    set: { if !$0 { authService.errorMessage = nil } }
                )
            ) {
                Button(AppStrings.done, role: .cancel) {}
            }
            .alert(
                AppStrings.exportFailed,
                isPresented: Binding(
                    get: { exportErrorMessage != nil },
                    set: { if !$0 { exportErrorMessage = nil } }
                )
            ) {
                Button(AppStrings.done, role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var signedOutSection: some View {
        Section(AppStrings.syncSection) {
            Text(AppStrings.syncSignedOutMessage)
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)

            SignInWithAppleButton(.signIn) { request in
                authService.prepareSignInRequest(request)
            } onCompletion: { result in
                Task {
                    await authService.handleSignInResult(result)
                    if authService.isSignedIn {
                        await syncEngine.syncNow()
                    }
                }
            }
            .frame(height: 44)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            // 카카오 로그인 (네이티브)
            Button {
                Task { await signInThenSync { await authService.signInWithKakao() } }
            } label: {
                Text(AppStrings.authKakaoSignIn)
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.99, green: 0.89, blue: 0.0))
            .foregroundStyle(.black)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }

        // 개발/테스트용 이메일 로그인 (시뮬레이터에서 Apple 없이 동기화 확인)
        Section {
            TextField(AppStrings.authEmail, text: $email)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()
            SecureField(AppStrings.authPassword, text: $password)
            HStack {
                Button(AppStrings.authSignIn) {
                    Task { await signInThenSync { await authService.signIn(email: email, password: password) } }
                }
                .disabled(email.isEmpty || password.isEmpty)
                Spacer()
                Button(AppStrings.authSignUp) {
                    Task { await signInThenSync { await authService.signUp(email: email, password: password) } }
                }
                .disabled(email.isEmpty || password.isEmpty)
            }
        } footer: {
            Text(AppStrings.authEmailSectionFooter)
        }
    }

    /// 인증 액션 실행 후 로그인됐으면 즉시 동기화
    private func signInThenSync(_ action: () async -> Void) async {
        await action()
        if authService.isSignedIn {
            await syncEngine.syncNow()
        }
    }

    /// 로그인 수단에 맞는 계정 라벨
    private var providerLabel: String {
        switch authService.provider {
        case "kakao": return "카카오"
        case "apple": return "Apple ID"
        case "email": return AppStrings.authEmail
        default: return AppStrings.accountSection
        }
    }

    private var accountSection: some View {
        Section(AppStrings.accountSection) {
            LabeledContent(providerLabel, value: authService.userEmail ?? "로그인됨")

            Button(AppStrings.signOut, role: .destructive) {
                Task { await authService.signOut() }
            }
        }
    }

    private var syncSection: some View {
        Section(AppStrings.syncSection) {
            LabeledContent(AppStrings.lastSynced) {
                if let lastSyncedAt = syncEngine.lastSyncedAt {
                    Text(lastSyncedAt.koreanDateTime)
                } else {
                    Text(AppStrings.lastSyncedNever)
                }
            }

            if let error = syncEngine.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(AppColors.destructive)
            }

            Button {
                Task { await syncEngine.syncNow() }
            } label: {
                if syncEngine.isSyncing {
                    HStack(spacing: AppSpacing.sm) {
                        ProgressView()
                        Text(AppStrings.syncing)
                    }
                } else {
                    Text(AppStrings.syncNow)
                }
            }
            .disabled(syncEngine.isSyncing)
        }
    }

    /// 유통기한·보증기한 알림 — 인증 상태와 무관하게 항상 표시
    private var notificationSection: some View {
        Section {
            Toggle(AppStrings.notificationEnable, isOn: Binding(
                get: { notificationScheduler.isEnabled },
                set: { newValue in
                    Task {
                        if newValue {
                            let granted = await notificationScheduler.requestAuthorizationIfNeeded()
                            notificationScheduler.isEnabled = granted
                        } else {
                            notificationScheduler.isEnabled = false
                        }
                        await notificationScheduler.refresh()
                    }
                }
            ))

            if notificationScheduler.isEnabled {
                ForEach(NotificationScheduler.availableOffsets, id: \.self) { offset in
                    Toggle(AppStrings.notificationPresetLabel(offsetDays: offset), isOn: Binding(
                        get: { notificationScheduler.presets.contains(offset) },
                        set: { isOn in
                            var presets = notificationScheduler.presets
                            if isOn {
                                presets.append(offset)
                            } else {
                                presets.removeAll { $0 == offset }
                            }
                            notificationScheduler.presets = presets
                            Task { await notificationScheduler.refresh() }
                        }
                    ))
                }

                Text(AppStrings.notificationTimeNote)
                    .font(.caption)
                    .foregroundStyle(AppColors.secondaryText)
            }

            if notificationScheduler.authorizationStatus == .denied {
                Text(AppStrings.notificationPermissionDenied)
                    .font(.caption)
                    .foregroundStyle(AppColors.destructive)

                Button(AppStrings.notificationOpenSettings) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        } header: {
            Text(AppStrings.notificationSection)
        }
    }

    /// CSV/JSON 내보내기 — 인증 상태와 무관하게 항상 표시
    private var dataSection: some View {
        Section {
            Button(AppStrings.exportCSV) {
                exportAndShare(exporter.exportCSV)
            }
            .disabled(exporter.isEmpty)

            Button(AppStrings.exportJSON) {
                exportAndShare(exporter.exportJSON)
            }
            .disabled(exporter.isEmpty)

            if exporter.isEmpty {
                Text(AppStrings.exportEmptyNote)
                    .font(.caption)
                    .foregroundStyle(AppColors.secondaryText)
            }
        } header: {
            Text(AppStrings.dataSection)
        }
    }

    /// 내보내기 파일 생성 후 공유 시트 표시, 실패 시 알림
    private func exportAndShare(_ makeURL: () throws -> URL) {
        do {
            shareURL = try makeURL()
            isShowingShareSheet = true
        } catch {
            exportErrorMessage = AppStrings.exportFailed
        }
    }
}

/// UIActivityViewController를 감싸는 공유 시트 — 온디맨드로 생성한 파일 URL 공유용
private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
