import SwiftUI
import VisionKit

/// VisionKit `DataScannerViewController` 래핑 — 인식된 첫 바코드 payload를 한 번만 콜백
struct BarcodeScannerView: UIViewControllerRepresentable {
    var onScan: (String) -> Void
    var onUnavailable: () -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [
                .barcode(symbologies: [.ean13, .ean8, .upce, .code39, .code128, .qr])
            ],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        // 최초 1회만 시작 — updateUIViewController가 반복 호출되어도 중복 시작하지 않는다
        guard !context.coordinator.didStartScanning else { return }
        context.coordinator.didStartScanning = true
        do {
            try uiViewController.startScanning()
        } catch {
            AppLogger.ui.error("바코드 스캐너 시작 실패: \(error.localizedDescription)")
            onUnavailable()
        }
    }

    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) {
        uiViewController.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onScan: onScan)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let onScan: (String) -> Void
        private var hasFired = false
        var didStartScanning = false

        init(onScan: @escaping (String) -> Void) {
            self.onScan = onScan
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didAdd addedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            guard !hasFired else { return }
            for item in addedItems {
                if case .barcode(let barcode) = item, let payload = barcode.payloadStringValue {
                    hasFired = true
                    onScan(payload)
                    break
                }
            }
        }
    }
}

/// 바코드 스캔 시트 — 기기가 지원하면 실시간 스캐너, 아니면 수동 입력 폴백을 표시한다.
/// 검은 화면/크래시를 막기 위해 `DataScannerViewController.isSupported/.isAvailable`을
/// 인스턴스 생성 전에 반드시 확인한다.
struct BarcodeScanSheet: View {
    var onScan: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var manualBarcode: String = ""
    @State private var scannerFailed = false

    private var isScannerAvailable: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    var body: some View {
        NavigationStack {
            Group {
                if isScannerAvailable && !scannerFailed {
                    BarcodeScannerView(
                        onScan: { payload in
                            onScan(payload)
                            dismiss()
                        },
                        onUnavailable: { scannerFailed = true }
                    )
                    .ignoresSafeArea(edges: .bottom)
                } else {
                    fallback
                }
            }
            .navigationTitle(AppStrings.barcodeScanTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppStrings.cancel) { dismiss() }
                }
            }
        }
    }

    private var fallback: some View {
        VStack(spacing: AppSpacing.lg) {
            Spacer()

            Image(systemName: "barcode.viewfinder")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.secondaryText)

            Text(AppStrings.barcodeScannerUnavailable)
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)
                .multilineTextAlignment(.center)

            TextField(AppStrings.barcodeManualPlaceholder, text: $manualBarcode)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.numbersAndPunctuation)

            Button(AppStrings.barcodeManualConfirm) {
                let trimmed = manualBarcode.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                onScan(trimmed)
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .disabled(manualBarcode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Spacer()
        }
        .padding(AppSpacing.lg)
    }
}
