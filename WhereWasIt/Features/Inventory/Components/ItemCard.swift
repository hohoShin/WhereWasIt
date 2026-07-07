import SwiftUI

/// 물건 목록 셀 — 썸네일 + 이름 + 위치 경로 + 태그
struct ItemCard: View {
    let item: Item

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            thumbnail

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(item.name)
                    .font(.headline)
                    .lineLimit(1)

                Label(item.locationPath, systemImage: "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(AppColors.secondaryText)
                    .lineLimit(1)

                if !item.tags.isEmpty {
                    Text(item.tags.map { "#\($0)" }.joined(separator: " "))
                        .font(.caption)
                        .foregroundStyle(AppColors.accent)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, AppSpacing.xs)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let photoPath = item.photoPath,
           let image = PhotoFileStore.loadImage(relativePath: photoPath) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: AppSpacing.thumbnailSize, height: AppSpacing.thumbnailSize)
                .clipShape(RoundedRectangle(cornerRadius: AppSpacing.sm))
        } else {
            RoundedRectangle(cornerRadius: AppSpacing.sm)
                .fill(AppColors.chipBackground)
                .frame(width: AppSpacing.thumbnailSize, height: AppSpacing.thumbnailSize)
                .overlay {
                    Image(systemName: "shippingbox")
                        .foregroundStyle(AppColors.secondaryText)
                }
        }
    }
}
