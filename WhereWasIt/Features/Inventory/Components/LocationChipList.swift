import SwiftUI

/// 위치 필터 칩 가로 스크롤 리스트
struct LocationChipList: View {
    let locations: [Location]
    // Location 객체 대신 ID를 보관 — 선택된 위치가 삭제돼도 파기된 @Model 참조로 인한 크래시가 없다.
    @Binding var selectedLocationID: UUID?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.sm) {
                chip(title: "전체", isSelected: selectedLocationID == nil) {
                    selectedLocationID = nil
                }
                ForEach(locations) { location in
                    chip(
                        title: location.name,
                        isSelected: selectedLocationID == location.id
                    ) {
                        selectedLocationID = location.id
                    }
                }
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, AppSpacing.sm)
        }
    }

    private func chip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, 6)
                .background(isSelected ? AppColors.accent : AppColors.chipBackground)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
