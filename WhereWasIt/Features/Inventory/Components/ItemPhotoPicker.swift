import SwiftUI
import PhotosUI

/// 물건 사진 선택 컴포넌트 — PhotosPicker + 미리보기 + 제거
struct ItemPhotoPicker: View {
    @Binding var photoData: Data?
    var existingPhotoPath: String?
    @Binding var removeExistingPhoto: Bool

    @State private var selectedPhoto: PhotosPickerItem?

    private var previewImage: UIImage? {
        if let photoData, let image = UIImage(data: photoData) {
            return image
        }
        if !removeExistingPhoto,
           let existingPhotoPath,
           let image = PhotoFileStore.loadImage(relativePath: existingPhotoPath) {
            return image
        }
        return nil
    }

    var body: some View {
        VStack(spacing: AppSpacing.sm) {
            if let previewImage {
                Image(uiImage: previewImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: AppSpacing.photoPreviewHeight)
                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadius))

                HStack {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label("사진 변경", systemImage: "photo")
                    }
                    Spacer()
                    Button(role: .destructive) {
                        photoData = nil
                        selectedPhoto = nil
                        removeExistingPhoto = true
                    } label: {
                        Label("사진 제거", systemImage: "trash")
                    }
                }
                .font(.subheadline)
            } else {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    VStack(spacing: AppSpacing.sm) {
                        Image(systemName: "camera.fill")
                            .font(.title2)
                        Text("사진 추가")
                            .font(.subheadline)
                    }
                    .foregroundStyle(AppColors.accent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 100)
                    .background(AppColors.chipBackground)
                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cornerRadius))
                }
            }
        }
        .onChange(of: selectedPhoto) { _, newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self) {
                    photoData = data
                    removeExistingPhoto = false
                }
            }
        }
    }
}
