import SwiftUI

/// 위치 필터 칩 가로 스크롤 리스트
struct LocationChipList: View {
    let locations: [Location]
    @Binding var selectedLocation: Location?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.sm) {
                chip(title: "전체", isSelected: selectedLocation == nil) {
                    selectedLocation = nil
                }
                ForEach(locations) { location in
                    chip(
                        title: location.name,
                        isSelected: selectedLocation?.id == location.id
                    ) {
                        selectedLocation = location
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
