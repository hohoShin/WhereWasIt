import SwiftUI

/// 공통 뷰 스타일 모음
enum AppTheme {
    static func applyCardStyle<Content: View>(_ content: Content) -> some View {
        content
            .padding(AppSpacing.md)
            .background(AppColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadius))
    }
}

extension View {
    func cardStyle() -> some View {
        AppTheme.applyCardStyle(self)
    }
}
