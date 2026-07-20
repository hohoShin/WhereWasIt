import Foundation
import UIKit
import Vision

/// Vision으로 인식한 한 줄 텍스트 — 가격 후보 여부와 파싱된 금액을 함께 담는다
struct RecognizedLine {
    let text: String
    let isPriceCandidate: Bool
    let priceValue: Double?
    let confidence: Float
}

enum TextRecognitionError: Error {
    case invalidImage
}

/// Vision `VNRecognizeTextRequest` 기반 텍스트 인식 서비스 — 사진/영수증에서 라인 단위 텍스트를 추출한다.
/// 인식 결과는 그대로 노출하고(전자동 파싱 없음), 가격처럼 보이는 라인만 휴리스틱으로 표시한다.
struct TextRecognitionService {
    private static let maxDimension: CGFloat = 2048
    private static let minConfidence: Float = 0.3

    func recognize(in image: UIImage) async throws -> [RecognizedLine] {
        let startedAt = Date()

        guard let cgImage = Self.downsampledCGImage(from: image, maxDimension: Self.maxDimension) ?? image.cgImage else {
            throw TextRecognitionError.invalidImage
        }
        // 회전된 사진(세로 촬영 등)도 정상 인식되도록 EXIF 방향을 그대로 전달
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        let observations = try await Self.performRecognition(cgImage: cgImage, orientation: orientation)

        let lines: [RecognizedLine] = observations.compactMap { observation in
            guard let candidate = observation.topCandidates(1).first,
                  candidate.confidence >= Self.minConfidence else { return nil }
            return Self.makeLine(text: candidate.string, confidence: candidate.confidence)
        }

        let elapsed = Date().timeIntervalSince(startedAt)
        AppLogger.ocr.info("텍스트 인식 완료: \(lines.count)줄, \(String(format: "%.2f", elapsed))초 소요")

        return lines
    }

    /// 백그라운드 큐에서 Vision 요청 수행 (메인 스레드 블로킹 방지)
    private static func performRecognition(
        cgImage: CGImage,
        orientation: CGImagePropertyOrientation
    ) async throws -> [VNRecognizedTextObservation] {
        try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ko-KR", "en-US"]
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            try handler.perform([request])
            return request.results ?? []
        }.value
    }

    /// 긴 변이 maxDimension을 넘으면 축소 (인식 지연 방지). 방향 메타데이터는 손대지 않는다.
    private static func downsampledCGImage(from image: UIImage, maxDimension: CGFloat) -> CGImage? {
        guard let cgImage = image.cgImage else { return nil }
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        let longEdge = max(width, height)
        guard longEdge > maxDimension else { return cgImage }

        let scale = maxDimension / longEdge
        let newSize = CGSize(width: (width * scale).rounded(), height: (height * scale).rounded())

        // 원본 방향 보정 없이(=.up) 픽셀 데이터만 축소 — 회전 방향은 별도로 Vision에 전달한다
        let rawImage = UIImage(cgImage: cgImage)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in
            rawImage.draw(in: CGRect(origin: .zero, size: newSize))
        }
        return resized.cgImage ?? cgImage
    }

    // MARK: - 가격 휴리스틱

    /// ₩ 접두사 / 콤마 구분 숫자 / 원 접미사를 선택적으로 포함하는 숫자 토큰 탐색
    private static let priceRegex: NSRegularExpression = {
        let pattern = #"(₩\s?)?([0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(\s?원)?"#
        // swiftlint:disable:next force_try
        return try! NSRegularExpression(pattern: pattern)
    }()

    private static func makeLine(text: String, confidence: Float) -> RecognizedLine {
        let (isPriceCandidate, priceValue) = detectPrice(in: text)
        return RecognizedLine(
            text: text,
            isPriceCandidate: isPriceCandidate,
            priceValue: priceValue,
            confidence: confidence
        )
    }

    /// 가격 후보 판정: 콤마 구분, ₩ 접두사, 원 접미사 중 하나라도 있거나 숫자가 3자리 이상이어야 함
    /// (예: "2개"의 "2"는 제외 — 단순 숫자만으로는 후보 처리하지 않는다)
    private static func detectPrice(in text: String) -> (Bool, Double?) {
        let nsText = text as NSString
        let matches = priceRegex.matches(in: text, range: NSRange(location: 0, length: nsText.length))

        for match in matches {
            let digitsRange = match.range(at: 2)
            guard digitsRange.location != NSNotFound else { continue }

            let digits = nsText.substring(with: digitsRange)
            let hasComma = digits.contains(",")
            let hasWonPrefix = match.range(at: 1).location != NSNotFound
            let hasWonSuffix = match.range(at: 3).location != NSNotFound
            let cleanDigits = digits.replacingOccurrences(of: ",", with: "")

            guard hasComma || hasWonPrefix || hasWonSuffix || cleanDigits.count >= 3 else { continue }
            guard let value = Double(cleanDigits) else { continue }
            return (true, value)
        }

        return (false, nil)
    }
}

// MARK: - CGImagePropertyOrientation 변환

/// Vision SDK에는 UIImage.Orientation → CGImagePropertyOrientation 기본 이니셜라이저가 없어 직접 매핑한다.
private extension CGImagePropertyOrientation {
    init(_ uiOrientation: UIImage.Orientation) {
        switch uiOrientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
