import Foundation

/// 인벤토리 데이터를 CSV/JSON 파일로 내보내기 — 파일은 임시 디렉터리에 생성되며
/// 호출측(UI)이 공유 시트로 전달한다
@MainActor
struct InventoryExporter {
    private let repository: InventoryRepository

    init(repository: InventoryRepository) {
        self.repository = repository
    }

    /// 내보낼 데이터가 전혀 없는지 여부 — UI에서 내보내기 버튼 비활성화에 사용
    var isEmpty: Bool {
        let items = (try? repository.fetchItems(query: ItemQuery())) ?? []
        let locations = (try? repository.fetchLocations()) ?? []
        let containers = (try? repository.fetchContainers(in: nil)) ?? []
        return items.isEmpty && locations.isEmpty && containers.isEmpty
    }

    /// 파일명·CSV 컬럼용 고정 포맷 (기기 언어와 무관, 한국어 표시용 `Date+Korean`과는 별개)
    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    // MARK: - CSV

    private static let csvHeader = [
        "이름", "설명", "카테고리", "태그", "위치", "수납공간",
        "구매일", "가격", "유통기한", "보증기한", "바코드", "등록일"
    ]

    /// 물건 목록을 평탄화한 단일 CSV 파일 생성 (Excel 한글 호환 BOM 포함)
    func exportCSV() throws -> URL {
        let items = try repository.fetchItems(query: ItemQuery())

        var lines: [String] = [Self.csvHeader.map(csvField).joined(separator: ",")]
        for item in items {
            let fields: [String] = [
                item.name,
                item.itemDescription ?? "",
                item.category ?? "",
                item.tags.joined(separator: ";"),
                item.location?.name ?? "",
                item.container?.name ?? "",
                item.purchasedAt.map(Self.dateFormatter.string) ?? "",
                item.price.map(Self.priceString) ?? "",
                item.expiresAt.map(Self.dateFormatter.string) ?? "",
                item.warrantyExpiresAt.map(Self.dateFormatter.string) ?? "",
                item.barcode ?? "",
                Self.dateFormatter.string(from: item.createdAt)
            ]
            lines.append(fields.map(csvField).joined(separator: ","))
        }

        let csvString = "\u{FEFF}" + lines.joined(separator: "\r\n")
        let url = exportURL(extension: "csv")
        try csvString.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    /// RFC 4180 이스케이프 — 쉼표/따옴표/줄바꿈이 포함된 필드는 따옴표로 감싸고
    /// 내부 `"`는 `""`로 이스케이프
    private func csvField(_ value: String) -> String {
        guard value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r") else {
            return value
        }
        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }

    /// 정수면 소수부 생략, 아니면 소수 둘째 자리까지 (그룹 구분자 없음 — CSV 친화적)
    private static func priceString(_ price: Double) -> String {
        price == price.rounded() ? String(format: "%.0f", price) : String(format: "%.2f", price)
    }

    // MARK: - JSON

    private struct ExportPayload: Encodable {
        var schemaVersion: Int
        var exportedAt: Date
        var locations: [ExportLocation]
        var containers: [ExportContainer]
        var items: [ExportItem]
    }

    private struct ExportLocation: Encodable {
        var id: UUID
        var name: String
        var createdAt: Date
    }

    private struct ExportContainer: Encodable {
        var id: UUID
        var name: String
        var locationName: String?
        var createdAt: Date
    }

    private struct ExportItem: Encodable {
        var id: UUID
        var name: String
        var itemDescription: String?
        var category: String?
        var tags: [String]
        var locationName: String?
        var containerName: String?
        var purchasedAt: Date?
        var price: Double?
        var expiresAt: Date?
        var warrantyExpiresAt: Date?
        var barcode: String?
        /// 사진 원본 바이너리는 제외 — 앱 내부 상대 경로 문자열만 포함
        var photoPath: String?
        var createdAt: Date
    }

    /// 위치/수납공간/물건 전체를 스키마 버전 포함 JSON으로 내보내기
    func exportJSON() throws -> URL {
        let items = try repository.fetchItems(query: ItemQuery())
        let locations = try repository.fetchLocations()
        let containers = try repository.fetchContainers(in: nil)

        let payload = ExportPayload(
            schemaVersion: 1,
            exportedAt: .now,
            locations: locations.map {
                ExportLocation(id: $0.id, name: $0.name, createdAt: $0.createdAt)
            },
            containers: containers.map {
                ExportContainer(id: $0.id, name: $0.name, locationName: $0.location?.name, createdAt: $0.createdAt)
            },
            items: items.map {
                ExportItem(
                    id: $0.id,
                    name: $0.name,
                    itemDescription: $0.itemDescription,
                    category: $0.category,
                    tags: $0.tags,
                    locationName: $0.location?.name,
                    containerName: $0.container?.name,
                    purchasedAt: $0.purchasedAt,
                    price: $0.price,
                    expiresAt: $0.expiresAt,
                    warrantyExpiresAt: $0.warrantyExpiresAt,
                    barcode: $0.barcode,
                    photoPath: $0.photoPath,
                    createdAt: $0.createdAt
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(payload)

        let url = exportURL(extension: "json")
        try data.write(to: url, options: .atomic)
        return url
    }

    // MARK: - 공통

    private func exportURL(extension ext: String) -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("WhereWasIt-\(Self.dateFormatter.string(from: .now))")
            .appendingPathExtension(ext)
    }
}
