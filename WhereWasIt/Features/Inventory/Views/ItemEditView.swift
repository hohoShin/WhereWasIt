import SwiftUI

/// 물건 등록/수정 폼
struct ItemEditView: View {
    @State private var viewModel: ItemFormViewModel
    var onSaved: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var showingBarcodeScanner = false
    @State private var showingTextRecognition = false

    /// 폼에 첨부된 현재 사진 — OCR 소스로 우선 사용 (새로 선택한 사진 > 기존 저장 사진)
    private var currentPhotoImage: UIImage? {
        if let photoData = viewModel.photoData, let image = UIImage(data: photoData) {
            return image
        }
        if !viewModel.removeExistingPhoto,
           let existingPhotoPath = viewModel.existingPhotoPath,
           let image = PhotoFileStore.loadImage(relativePath: existingPhotoPath) {
            return image
        }
        return nil
    }

    init(
        repository: InventoryRepository,
        item: Item? = nil,
        initialBarcode: String? = nil,
        onSaved: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: ItemFormViewModel(repository: repository, item: item, initialBarcode: initialBarcode))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(AppStrings.itemPhoto) {
                    ItemPhotoPicker(
                        photoData: $viewModel.photoData,
                        existingPhotoPath: viewModel.existingPhotoPath,
                        removeExistingPhoto: $viewModel.removeExistingPhoto
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)

                    Button {
                        showingTextRecognition = true
                    } label: {
                        Label(AppStrings.ocrButton, systemImage: "text.viewfinder")
                    }
                }

                Section {
                    TextField(AppStrings.itemNamePlaceholder, text: $viewModel.name)
                    TextField(AppStrings.itemDescription, text: $viewModel.itemDescription, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section(AppStrings.location) {
                    Picker(AppStrings.selectLocation, selection: $viewModel.selectedLocation) {
                        Text(AppStrings.none).tag(nil as Location?)
                        ForEach(viewModel.locations) { location in
                            Text(location.name).tag(Optional(location))
                        }
                    }

                    if viewModel.selectedLocation != nil {
                        Picker(AppStrings.selectContainer, selection: $viewModel.selectedContainer) {
                            Text(AppStrings.none).tag(nil as Container?)
                            ForEach(viewModel.containers) { container in
                                Text(container.name).tag(Optional(container))
                            }
                        }
                    }
                }

                Section {
                    Picker(AppStrings.itemCategory, selection: $viewModel.category) {
                        Text(AppStrings.none).tag(nil as String?)
                        ForEach(AppStrings.defaultCategories, id: \.self) { category in
                            Text(category).tag(Optional(category))
                        }
                    }
                    TextField(AppStrings.itemTagsPlaceholder, text: $viewModel.tagsText)
                        .textInputAutocapitalization(.never)
                }

                Section {
                    Toggle(AppStrings.itemPurchasedAt, isOn: $viewModel.hasPurchaseDate)
                    if viewModel.hasPurchaseDate {
                        DatePicker(
                            AppStrings.itemPurchasedAt,
                            selection: $viewModel.purchasedAt,
                            displayedComponents: .date
                        )
                    }
                    TextField(AppStrings.itemPrice, text: $viewModel.priceText)
                        .keyboardType(.decimalPad)
                }

                Section(AppStrings.itemDueSection) {
                    Toggle(AppStrings.itemExpiresAt, isOn: $viewModel.hasExpiresAt)
                    if viewModel.hasExpiresAt {
                        DatePicker(
                            AppStrings.itemExpiresAt,
                            selection: $viewModel.expiresAt,
                            displayedComponents: .date
                        )
                    }

                    Toggle(AppStrings.itemWarrantyExpiresAt, isOn: $viewModel.hasWarrantyExpiresAt)
                    if viewModel.hasWarrantyExpiresAt {
                        DatePicker(
                            AppStrings.itemWarrantyExpiresAt,
                            selection: $viewModel.warrantyExpiresAt,
                            displayedComponents: .date
                        )
                    }
                }

                Section(AppStrings.barcodeSection) {
                    HStack {
                        TextField(
                            AppStrings.barcodeManualPlaceholder,
                            text: Binding(
                                get: { viewModel.barcode ?? "" },
                                set: { viewModel.barcode = $0 }
                            )
                        )
                        .font(.system(.body, design: .monospaced))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                        if let barcode = viewModel.barcode, !barcode.isEmpty {
                            Button {
                                viewModel.barcode = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(AppColors.secondaryText)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        showingBarcodeScanner = true
                    } label: {
                        Label(AppStrings.barcodeScanButton, systemImage: "barcode.viewfinder")
                    }
                }
            }
            .navigationTitle(viewModel.isEditMode ? AppStrings.editItem : AppStrings.newItem)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppStrings.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppStrings.save) {
                        Task {
                            if await viewModel.save() {
                                onSaved()
                                dismiss()
                            }
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
            .onAppear { viewModel.load() }
            .onChange(of: viewModel.selectedLocation) { _, _ in
                viewModel.reloadContainers()
            }
            .sheet(isPresented: $showingBarcodeScanner) {
                BarcodeScanSheet { payload in
                    viewModel.barcode = payload
                }
            }
            .sheet(isPresented: $showingTextRecognition) {
                TextRecognitionSheet(sourceImage: currentPhotoImage) { name, description, price in
                    viewModel.applyRecognized(name: name, description: description, price: price)
                }
            }
            .alert(
                viewModel.errorMessage ?? "",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { if !$0 { viewModel.errorMessage = nil } }
                )
            ) {
                Button(AppStrings.done, role: .cancel) {}
            }
        }
    }
}
