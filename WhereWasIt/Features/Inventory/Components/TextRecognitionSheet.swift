import SwiftUI
import PhotosUI
import Observation

/// 텍스트 인식 시트 상태 — 인식된 라인별 할당(이름/설명/가격)을 추적한다
@Observable
@MainActor
final class TextRecognitionViewModel {
    enum Assignment {
        case name
        case description
        case price
    }

    enum Phase {
        case pickingImage
        case recognizing
        case result
        case failed
    }

    private let service = TextRecognitionService()

    private(set) var sourceImage: UIImage?
    private(set) var lines: [RecognizedLine] = []
    private(set) var phase: Phase
    var assignments: [Int: Assignment] = [:]

    init(sourceImage: UIImage?) {
        self.sourceImage = sourceImage
        self.phase = sourceImage == nil ? .pickingImage : .recognizing
    }

    func setSourceImage(_ image: UIImage) {
        sourceImage = image
        phase = .recognizing
    }

    func recognize() async {
        guard let sourceImage else { return }
        phase = .recognizing
        do {
            let result = try await service.recognize(in: sourceImage)
            lines = result
            // 가격 후보 라인은 기본으로 가격 항목에 미리 선택해 둔다
            assignments = Dictionary(uniqueKeysWithValues: result.enumerated()
                .filter { $0.element.isPriceCandidate }
                .map { ($0.offset, Assignment.price) })
            phase = .result
        } catch {
            AppLogger.ocr.error("텍스트 인식 실패: \(error.localizedDescription)")
            phase = .failed
        }
    }

    /// 같은 항목을 다시 탭하면 해제, 이름/가격은 단일 선택이라 기존 항목을 비운다
    func assign(_ assignment: Assignment, at index: Int) {
        if assignments[index] == assignment {
            assignments[index] = nil
            return
        }
        if assignment != .description {
            for key in assignments.keys where assignments[key] == assignment {
                assignments[key] = nil
            }
        }
        assignments[index] = assignment
    }

    var nameResult: String? {
        guard let index = assignments.first(where: { $0.value == .name })?.key else { return nil }
        return lines[index].text
    }

    var descriptionResult: String? {
        let texts = assignments
            .filter { $0.value == .description }
            .sorted { $0.key < $1.key }
            .map { lines[$0.key].text }
        return texts.isEmpty ? nil : texts.joined(separator: "\n")
    }

    var priceResult: Double? {
        guard let index = assignments.first(where: { $0.value == .price })?.key else { return nil }
        return lines[index].priceValue
    }
}

extension TextRecognitionViewModel.Assignment: Equatable {}

/// 사진(또는 새로 선택한 사진)에서 텍스트를 인식해 이름/설명/가격 필드에 프리필하는 시트.
/// 여기서 사용하는 이미지는 인식 전용이며 저장하지 않는다 (물건 사진과 무관).
struct TextRecognitionSheet: View {
    /// 인식 소스 — 폼에 첨부된 사진 / 카메라 촬영 / 보관함 선택
    enum Source {
        case image(UIImage)
        case camera
        case library
    }

    var onApply: (_ name: String?, _ description: String?, _ price: Double?) -> Void

    private let initialSource: Source

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: TextRecognitionViewModel
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var showingLibrary = false
    @State private var didAutoPresent = false

    init(
        source: Source,
        onApply: @escaping (_ name: String?, _ description: String?, _ price: Double?) -> Void
    ) {
        self.onApply = onApply
        self.initialSource = source
        if case .image(let image) = source {
            _viewModel = State(initialValue: TextRecognitionViewModel(sourceImage: image))
        } else {
            _viewModel = State(initialValue: TextRecognitionViewModel(sourceImage: nil))
        }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(AppStrings.ocrTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(AppStrings.cancel) { dismiss() }
                    }
                    if viewModel.phase == .result {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(AppStrings.ocrApply) {
                                onApply(viewModel.nameResult, viewModel.descriptionResult, viewModel.priceResult)
                                dismiss()
                            }
                        }
                    }
                }
                .task {
                    switch initialSource {
                    case .image:
                        if viewModel.phase == .recognizing && viewModel.lines.isEmpty {
                            await viewModel.recognize()
                        }
                    case .camera:
                        // 카메라/보관함 소스는 시트가 뜨자마자 해당 선택 UI를 바로 띄운다
                        if !didAutoPresent {
                            didAutoPresent = true
                            showingCamera = true
                        }
                    case .library:
                        if !didAutoPresent {
                            didAutoPresent = true
                            showingLibrary = true
                        }
                    }
                }
                .photosPicker(isPresented: $showingLibrary, selection: $selectedPhoto, matching: .images)
                .fullScreenCover(isPresented: $showingCamera) {
                    CameraPicker { data in
                        guard let image = UIImage(data: data) else { return }
                        viewModel.setSourceImage(image)
                        Task { await viewModel.recognize() }
                    }
                    .ignoresSafeArea()
                }
                .onChange(of: selectedPhoto) { _, newValue in
                    guard let newValue else { return }
                    selectedPhoto = nil
                    Task {
                        guard let data = try? await newValue.loadTransferable(type: Data.self),
                              let image = UIImage(data: data) else { return }
                        viewModel.setSourceImage(image)
                        await viewModel.recognize()
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.phase {
        case .pickingImage:
            pickImageView
        case .recognizing:
            recognizingView
        case .result:
            if viewModel.lines.isEmpty {
                EmptyStateView(
                    systemImage: "text.viewfinder",
                    title: AppStrings.ocrEmptyTitle,
                    message: AppStrings.ocrEmptyMessage
                )
            } else {
                resultList
            }
        case .failed:
            failedView
        }
    }

    private var pickImageView: some View {
        VStack(spacing: AppSpacing.lg) {
            Spacer()

            Image(systemName: "text.viewfinder")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.secondaryText)

            Text(AppStrings.ocrPickPhotoPrompt)
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)
                .multilineTextAlignment(.center)

            if CameraPicker.isAvailable {
                Button {
                    showingCamera = true
                } label: {
                    Label(AppStrings.ocrSourceCamera, systemImage: "camera")
                }
                .buttonStyle(.borderedProminent)

                Button {
                    showingLibrary = true
                } label: {
                    Label(AppStrings.ocrSourceLibrary, systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.bordered)
            } else {
                Button {
                    showingLibrary = true
                } label: {
                    Label(AppStrings.ocrSourceLibrary, systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.borderedProminent)
            }

            Spacer()
        }
        .padding(AppSpacing.lg)
    }

    private var recognizingView: some View {
        VStack(spacing: AppSpacing.lg) {
            Spacer()
            ProgressView()
            Text(AppStrings.ocrRecognizing)
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)
            Spacer()
        }
    }

    private var failedView: some View {
        VStack(spacing: AppSpacing.lg) {
            Spacer()

            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.secondaryText)

            Text(AppStrings.ocrErrorTitle)
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)

            Button(AppStrings.ocrRetry) {
                Task { await viewModel.recognize() }
            }
            .buttonStyle(.borderedProminent)

            Spacer()
        }
        .padding(AppSpacing.lg)
    }

    private var resultList: some View {
        List {
            ForEach(Array(viewModel.lines.enumerated()), id: \.offset) { index, line in
                lineRow(index: index, line: line)
            }
        }
        .listStyle(.plain)
    }

    private func lineRow(index: Int, line: RecognizedLine) -> some View {
        Menu {
            assignmentButton(.name, title: AppStrings.ocrAssignName, index: index)
            assignmentButton(.description, title: AppStrings.ocrAssignDescription, index: index)
            if line.isPriceCandidate {
                assignmentButton(.price, title: AppStrings.ocrAssignPrice, index: index)
            }
        } label: {
            HStack(alignment: .top, spacing: AppSpacing.sm) {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(line.text)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)

                    if let badge = assignmentLabel(index: index) {
                        Text(badge)
                            .font(.caption)
                            .foregroundStyle(AppColors.accent)
                    }
                }

                Spacer(minLength: AppSpacing.sm)

                if line.isPriceCandidate {
                    Text(AppStrings.ocrPriceCandidateBadge)
                        .font(.caption2)
                        .padding(.horizontal, AppSpacing.sm)
                        .padding(.vertical, 2)
                        .background(AppColors.chipBackground)
                        .clipShape(Capsule())
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func assignmentButton(
        _ assignment: TextRecognitionViewModel.Assignment,
        title: String,
        index: Int
    ) -> some View {
        Button {
            viewModel.assign(assignment, at: index)
        } label: {
            if viewModel.assignments[index] == assignment {
                Label(title, systemImage: "checkmark")
            } else {
                Text(title)
            }
        }
    }

    private func assignmentLabel(index: Int) -> String? {
        switch viewModel.assignments[index] {
        case .name: AppStrings.ocrAssignName
        case .description: AppStrings.ocrAssignDescription
        case .price: AppStrings.ocrAssignPrice
        case nil: nil
        }
    }
}
