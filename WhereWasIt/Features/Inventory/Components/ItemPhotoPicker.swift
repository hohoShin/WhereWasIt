import SwiftUI
import PhotosUI

/// 물건 사진 선택 컴포넌트 — 촬영/보관함 선택 + 미리보기 + 제거
struct ItemPhotoPicker: View {
    @Binding var photoData: Data?
    var existingPhotoPath: String?
    @Binding var removeExistingPhoto: Bool

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isShowingSourceDialog = false
    @State private var isShowingCamera = false
    @State private var isShowingLibrary = false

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
                    Button {
                        presentSourcePicker()
                    } label: {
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
                Button {
                    presentSourcePicker()
                } label: {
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
                .buttonStyle(.plain)
            }
        }
        .confirmationDialog("사진 추가", isPresented: $isShowingSourceDialog) {
            Button {
                isShowingCamera = true
            } label: {
                Label("사진 촬영", systemImage: "camera")
            }
            Button {
                isShowingLibrary = true
            } label: {
                Label("보관함에서 선택", systemImage: "photo.on.rectangle")
            }
        }
        .photosPicker(isPresented: $isShowingLibrary, selection: $selectedPhoto, matching: .images)
        .fullScreenCover(isPresented: $isShowingCamera) {
            CameraPicker { data in
                photoData = data
                removeExistingPhoto = false
            }
            .ignoresSafeArea()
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

    /// 카메라가 있으면 촬영/보관함 선택 메뉴, 없으면(시뮬레이터) 바로 보관함
    private func presentSourcePicker() {
        if CameraPicker.isAvailable {
            isShowingSourceDialog = true
        } else {
            isShowingLibrary = true
        }
    }
}
