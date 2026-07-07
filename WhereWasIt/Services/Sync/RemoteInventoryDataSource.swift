import Foundation
import Supabase

/// Supabase PostgREST/Storage 호출 래퍼
/// 모든 호출은 로그인 사용자의 JWT로 실행되며 RLS가 본인 데이터만 허용
@MainActor
final class RemoteInventoryDataSource {
    private let client: SupabaseClient
    private static let photoBucket = "item-photos"

    init(client: SupabaseClient) {
        self.client = client
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    // MARK: - Upsert (push)

    func upsertLocations(_ rows: [RemoteLocation]) async throws {
        guard !rows.isEmpty else { return }
        try await client.from("locations").upsert(rows).execute()
    }

    func upsertContainers(_ rows: [RemoteContainer]) async throws {
        guard !rows.isEmpty else { return }
        try await client.from("containers").upsert(rows).execute()
    }

    func upsertItems(_ rows: [RemoteItem]) async throws {
        guard !rows.isEmpty else { return }
        try await client.from("items").upsert(rows).execute()
    }

    // MARK: - Soft delete (push)

    func softDelete(table: String, ids: [UUID]) async throws {
        guard !ids.isEmpty else { return }
        let now = Self.isoFormatter.string(from: .now)
        try await client.from(table)
            .update(["deleted_at": now])
            .in("id", values: ids.map(\.uuidString))
            .execute()
    }

    // MARK: - Fetch (pull) — updated_at > cursor

    func fetchLocations(since cursor: Date?) async throws -> [RemoteLocation] {
        try await fetchRows(table: "locations", since: cursor)
    }

    func fetchContainers(since cursor: Date?) async throws -> [RemoteContainer] {
        try await fetchRows(table: "containers", since: cursor)
    }

    func fetchItems(since cursor: Date?) async throws -> [RemoteItem] {
        try await fetchRows(table: "items", since: cursor)
    }

    private func fetchRows<Row: Decodable>(table: String, since cursor: Date?) async throws -> [Row] {
        let base = client.from(table).select()
        let filtered: PostgrestFilterBuilder
        if let cursor {
            filtered = base.gt("updated_at", value: Self.isoFormatter.string(from: cursor))
        } else {
            filtered = base
        }
        return try await filtered
            .order("updated_at", ascending: true)
            .execute()
            .value
    }

    // MARK: - Storage (사진)

    /// 원격 경로: <user_id>/<파일명> — Storage RLS의 사용자 폴더 격리 규칙
    private func remotePhotoPath(userID: UUID, relativePath: String) -> String {
        let fileName = (relativePath as NSString).lastPathComponent
        return "\(userID.uuidString.lowercased())/\(fileName)"
    }

    func uploadPhoto(userID: UUID, relativePath: String, data: Data) async throws {
        try await client.storage.from(Self.photoBucket).upload(
            remotePhotoPath(userID: userID, relativePath: relativePath),
            data: data,
            options: FileOptions(contentType: "image/jpeg", upsert: true)
        )
    }

    func downloadPhoto(userID: UUID, relativePath: String) async throws -> Data {
        try await client.storage.from(Self.photoBucket).download(
            path: remotePhotoPath(userID: userID, relativePath: relativePath)
        )
    }
}
