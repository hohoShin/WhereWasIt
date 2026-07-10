import SwiftUI
import AuthenticationServices

/// 설정 — 계정(Sign in with Apple) + 동기화 상태
struct SettingsView: View {
    let authService: AuthService
    let syncEngine: SyncEngine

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
            }
            .navigationTitle(AppStrings.tabSettings)
            .alert(
                authService.errorMessage ?? "",
                isPresented: Binding(
                    get: { authService.errorMessage != nil },
                    set: { if !$0 { authService.errorMessage = nil } }
                )
            ) {
                Button(AppStrings.done, role: .cancel) {}
            }
        }
    }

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
        }
    }

    private var accountSection: some View {
        Section(AppStrings.accountSection) {
            LabeledContent("Apple ID", value: authService.userEmail ?? "로그인됨")

            Button(AppStrings.signOut, role: .destructive) {
                Task { await authService.signOut() }
            }
        }
    }

    private var syncSection: some View {
        Section(AppStrings.syncSection) {
            LabeledContent(AppStrings.lastSynced) {
                if let lastSyncedAt = syncEngine.lastSyncedAt {
                    Text(lastSyncedAt.formatted(date: .abbreviated, time: .shortened))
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
}
