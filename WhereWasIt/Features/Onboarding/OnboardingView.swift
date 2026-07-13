import SwiftUI

/// 첫 실행 시 보여주는 단계별 사용법 가이드 (설정 > 사용법 보기로 재열람 가능)
struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var currentPage = 0

    private struct Step {
        let badge: String?
        let systemImage: String
        let title: String
        let message: String
    }

    private let steps: [Step] = [
        Step(
            badge: nil,
            systemImage: "shippingbox.fill",
            title: "물건의 자리를 기억하세요",
            message: "어디에 뒀는지 잊어버리기 쉬운 물건들을\n기록해 두고 필요할 때 바로 찾아보세요."
        ),
        Step(
            badge: "1단계",
            systemImage: "map.fill",
            title: "위치 등록",
            message: "위치 탭에서 거실, 안방, 창고처럼\n물건을 보관하는 큰 공간을 먼저 등록하세요."
        ),
        Step(
            badge: "2단계",
            systemImage: "archivebox.fill",
            title: "수납공간 추가",
            message: "위치를 탭해 서랍, 박스 같은 수납 단위를 추가하면\n물건의 자리를 더 정확하게 기록할 수 있어요."
        ),
        Step(
            badge: "3단계",
            systemImage: "camera.fill",
            title: "물건 등록",
            message: "물건 탭의 + 버튼으로 사진과 함께 등록하고\n위치·수납공간·카테고리·태그를 지정하세요."
        ),
        Step(
            badge: "4단계",
            systemImage: "magnifyingglass",
            title: "검색으로 바로 찾기",
            message: "이름, 태그, 메모로 검색하고 필터로 좁혀보세요.\n로그인하면 여러 기기에서 동기화됩니다."
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button(AppStrings.onboardingSkip) { dismiss() }
                    .foregroundStyle(AppColors.secondaryText)
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.top, AppSpacing.lg)

            TabView(selection: $currentPage) {
                ForEach(steps.indices, id: \.self) { index in
                    stepPage(steps[index])
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if currentPage == steps.count - 1 {
                    dismiss()
                } else {
                    withAnimation { currentPage += 1 }
                }
            } label: {
                Text(currentPage == steps.count - 1 ? AppStrings.onboardingStart : AppStrings.onboardingNext)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.accent)
            .padding(.horizontal, AppSpacing.xl)
            .padding(.bottom, AppSpacing.xl)
        }
        .interactiveDismissDisabled()
    }

    private func stepPage(_ step: Step) -> some View {
        VStack(spacing: AppSpacing.lg) {
            Spacer()

            Image(systemName: step.systemImage)
                .font(.system(size: 56))
                .foregroundStyle(AppColors.accent)
                .frame(width: 128, height: 128)
                .background(AppColors.accent.opacity(0.12), in: Circle())

            if let badge = step.badge {
                Text(badge)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppColors.accent)
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, AppSpacing.xs)
                    .background(AppColors.accent.opacity(0.12), in: Capsule())
            }

            Text(step.title)
                .font(.title2.weight(.bold))

            Text(step.message)
                .font(.callout)
                .foregroundStyle(AppColors.secondaryText)
                .multilineTextAlignment(.center)
                .lineSpacing(4)

            Spacer()
            // 페이지 인디케이터와 겹치지 않도록 하단 여백 확보
            Spacer().frame(height: AppSpacing.xl)
        }
        .padding(.horizontal, AppSpacing.xl)
    }
}

#Preview {
    OnboardingView()
}
