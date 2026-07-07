import SwiftUI

/// 커스텀 검색 입력 필드 — .searchable을 쓸 수 없는 Sheet 내부 등에서 사용
struct SearchBarView: View {
    @Binding var text: String
    var placeholder: String = AppStrings.searchPrompt

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppColors.secondaryText)

            TextField(placeholder, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppColors.secondaryText)
                }
            }
        }
        .padding(AppSpacing.sm)
        .background(AppColors.chipBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.sm))
    }
}
