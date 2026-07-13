import SwiftUI

/// 물건 상세 — 위치 경로, 사진, 메타 정보
struct ItemDetailView: View {
    private let repository: InventoryRepository
    let item: Item
    var onChanged: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var showingEditSheet = false
    @State private var showingDeleteConfirm = false

    init(repository: InventoryRepository, item: Item, onChanged: @escaping () -> Void = {}) {
        self.repository = repository
        self.item = item
        self.onChanged = onChanged
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                photo

                // 위치 경로 (예: 거실 > TV장 왼쪽 서랍)
                Label(item.locationPath, systemImage: "mappin.and.ellipse")
                    .font(.headline)
                    .foregroundStyle(AppColors.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()

                infoSection
            }
            .padding(AppSpacing.lg)
        }
        .background(AppColors.groupedBackground)
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Label(AppStrings.edit, systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Label(AppStrings.delete, systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            ItemEditView(repository: repository, item: item) {
                onChanged()
            }
        }
        .confirmationDialog(
            "'\(item.name)' 물건을 삭제할까요?",
            isPresented: $showingDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(AppStrings.delete, role: .destructive) {
                deleteItem()
            }
        }
    }

    @ViewBuilder
    private var photo: some View {
        if let photoPath = item.photoPath,
           let image = PhotoFileStore.loadImage(relativePath: photoPath) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .frame(height: AppSpacing.photoPreviewHeight)
                .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadius))
        }
    }

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            if let category = item.category {
                infoRow(label: AppStrings.itemCategory, value: category)
            }
            if !item.tags.isEmpty {
                infoRow(
                    label: AppStrings.itemTags,
                    value: item.tags.map { "#\($0)" }.joined(separator: " ")
                )
            }
            if let description = item.itemDescription, !description.isEmpty {
                infoRow(label: AppStrings.itemDescription, value: description)
            }
            if let purchasedAt = item.purchasedAt {
                infoRow(
                    label: AppStrings.itemPurchasedAt,
                    value: purchasedAt.koreanDate
                )
            }
            if let expiresAt = item.expiresAt {
                dueDateRow(label: AppStrings.itemExpiresAt, date: expiresAt)
            }
            if let warrantyExpiresAt = item.warrantyExpiresAt {
                dueDateRow(label: AppStrings.itemWarrantyExpiresAt, date: warrantyExpiresAt)
            }
            if let price = item.price {
                infoRow(
                    label: AppStrings.itemPrice,
                    value: price.formatted(.currency(code: "KRW"))
                )
            }
            if let barcode = item.barcode, !barcode.isEmpty {
                barcodeRow(value: barcode)
            }
            infoRow(
                label: "등록일",
                value: item.createdAt.koreanDate
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func infoRow(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(label)
                .font(.caption)
                .foregroundStyle(AppColors.secondaryText)
            Text(value)
                .font(.body)
        }
    }

    /// 바코드 표시 — 원문 문자열을 고정폭 글꼴로 표기
    private func barcodeRow(value: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(AppStrings.barcodeSection)
                .font(.caption)
                .foregroundStyle(AppColors.secondaryText)
            Text(value)
                .font(.system(.body, design: .monospaced))
        }
    }

    /// 유통기한·보증기한 표시 — 날짜 + D-day 뱃지("D-3", "오늘", "만료됨")
    private func dueDateRow(label: String, date: Date) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(label)
                .font(.caption)
                .foregroundStyle(AppColors.secondaryText)
            HStack(spacing: AppSpacing.sm) {
                Text(date.koreanDate)
                    .font(.body)
                Text(AppStrings.dDayBadge(daysLeft: date.daysFromToday))
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, AppSpacing.sm)
                    .padding(.vertical, 2)
                    .background(AppColors.chipBackground)
                    .clipShape(Capsule())
            }
        }
    }

    private func deleteItem() {
        do {
            try DeleteItemUseCase(repository: repository).execute(item: item)
            onChanged()
            dismiss()
        } catch {
            AppLogger.ui.error("물건 삭제 실패: \(error.localizedDescription)")
        }
    }
}
