import Foundation
import Observation
import SwiftData
import Supabase

/// 오프라인 우선 양방향 동기화 엔진
/// - Push: needsSync 레코드 upsert + 톰스톤 soft delete (FK 순서: Location → Container → Item)
/// - Pull: 테이블별 updated_at 커서 이후 변경분 적용, 충돌은 LWW(updatedAt 비교)
@Observable
@MainActor
final class SyncEngine {
    private let context: ModelContext
    private let auth: AuthService
    private let dataSource: RemoteInventoryDataSource?

    private(set) var isSyncing = false
    private(set) var lastError: String?
    private(set) var lastSyncedAt: Date?

    private var debounceTask: Task<Void, Never>?
    /// 동기화 진행 중 들어온 변경 요청 — 현재 사이클 종료 후 한 번 더 실행
    private var pendingResync = false

    /// 동기화 성공 시 호출 — 원격 pull(수정/soft delete)로 알림 재스케줄이 필요할 때 사용
    var onSyncApplied: (() -> Void)?

    private enum DefaultsKey {
        static let lastSyncedAt = "sync.lastSyncedAt"
        static let lastUserID = "sync.lastUserID"
        static func cursor(_ table: String) -> String { "sync.cursor.\(table)" }
    }

    var isEnabled: Bool { dataSource != nil && auth.isSignedIn }

    /// 저장 실패 시 메모리 변경분 롤백 — 커밋되지 않은 상태가 남지 않도록 보장
    private func saveOrRollback() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    init(context: ModelContext, auth: AuthService, client: SupabaseClient?) {
        self.context = context
        self.auth = auth
        self.dataSource = client.map(RemoteInventoryDataSource.init)
        self.lastSyncedAt = UserDefaults.standard.object(forKey: DefaultsKey.lastSyncedAt) as? Date
    }

    /// 로컬 변경/포그라운드 진입 시 debounce 후 동기화
    func scheduleSync() {
        guard isEnabled else { return }
        debounceTask?.cancel()
        debounceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            await self?.syncNow()
        }
    }

    func syncNow() async {
        guard let dataSource, let userID = auth.userID else { return }
        if isSyncing {
            pendingResync = true
            return
        }
        isSyncing = true
        lastError = nil
        defer { isSyncing = false }

        do {
            try handleAccountChangeIfNeeded(userID: userID)

            // 1) 삭제 push — 삭제는 수정보다 우선 (톰스톤이 있는 한 원격 soft delete 보장)
            try await pushDeletions(dataSource)

            // 2) Pull 먼저 — 원격 변경분을 LWW로 로컬에 병합한 뒤에 push해야
            //    원격의 더 최신 데이터를 로컬 구버전으로 덮어쓰지 않음
            try await pullLocations(dataSource)
            try await pullContainers(dataSource)
            try await pullItems(dataSource, userID: userID)

            // 3) Push — LWW에서 살아남은(로컬이 최신인) 변경분만 needsSync로 남아 있음
            try await pushLocations(dataSource)
            try await pushContainers(dataSource)
            try await pushItems(dataSource, userID: userID)

            lastSyncedAt = .now
            UserDefaults.standard.set(lastSyncedAt, forKey: DefaultsKey.lastSyncedAt)
            onSyncApplied?()
        } catch {
            lastError = error.localizedDescription
            AppLogger.sync.error("동기화 실패: \(error.localizedDescription)")
        }

        // 동기화 도중 발생한 로컬 변경분이 있으면 한 사이클 더 예약
        if pendingResync {
            pendingResync = false
            scheduleSync()
        }
    }

    /// 다른 Apple 계정으로 로그인한 경우: 커서 초기화 + 전체 재푸시 표시
    /// (로컬 데이터를 새 계정으로 이관하고 원격 데이터와 LWW 병합)
    private func handleAccountChangeIfNeeded(userID: UUID) throws {
        let defaults = UserDefaults.standard
        let stored = defaults.string(forKey: DefaultsKey.lastUserID)
        guard stored != userID.uuidString else { return }

        for table in ["locations", "containers", "items"] {
            defaults.removeObject(forKey: DefaultsKey.cursor(table))
        }
        if stored != nil {
            try context.fetch(FetchDescriptor<Location>()).forEach { $0.needsSync = true }
            try context.fetch(FetchDescriptor<Container>()).forEach { $0.needsSync = true }
            try context.fetch(FetchDescriptor<Item>()).forEach { $0.needsSync = true }
            try saveOrRollback()
        }
        defaults.set(userID.uuidString, forKey: DefaultsKey.lastUserID)
    }

    // MARK: - Push

    private func pushDeletions(_ dataSource: RemoteInventoryDataSource) async throws {
        let tombstones = try context.fetch(FetchDescriptor<PendingDeletion>())
        guard !tombstones.isEmpty else { return }

        for type in [PendingDeletion.EntityType.item, .container, .location] {
            let ids = tombstones.filter { $0.entityType == type }.map(\.entityID)
            try await dataSource.softDelete(table: type.tableName, ids: ids)
        }
        tombstones.forEach(context.delete)
        try saveOrRollback()
    }

    private func pushLocations(_ dataSource: RemoteInventoryDataSource) async throws {
        let dirty = try context.fetch(
            FetchDescriptor<Location>(predicate: #Predicate { $0.needsSync == true })
        )
        guard !dirty.isEmpty else { return }
        try await dataSource.upsertLocations(dirty.map(RemoteLocation.init))
        dirty.forEach { $0.needsSync = false }
        try saveOrRollback()
    }

    private func pushContainers(_ dataSource: RemoteInventoryDataSource) async throws {
        let dirty = try context.fetch(
            FetchDescriptor<Container>(predicate: #Predicate { $0.needsSync == true })
        )
        guard !dirty.isEmpty else { return }
        try await dataSource.upsertContainers(dirty.map(RemoteContainer.init))
        dirty.forEach { $0.needsSync = false }
        try saveOrRollback()
    }

    private func pushItems(_ dataSource: RemoteInventoryDataSource, userID: UUID) async throws {
        let dirty = try context.fetch(
            FetchDescriptor<Item>(predicate: #Predicate { $0.needsSync == true })
        )
        guard !dirty.isEmpty else { return }

        for item in dirty {
            if let photoPath = item.photoPath,
               let data = PhotoFileStore.loadData(relativePath: photoPath) {
                try await dataSource.uploadPhoto(
                    userID: userID, relativePath: photoPath, data: data
                )
            }
        }
        try await dataSource.upsertItems(dirty.map(RemoteItem.init))
        dirty.forEach { $0.needsSync = false }
        try saveOrRollback()
    }

    // MARK: - Pull

    private func cursor(for table: String) -> Date? {
        UserDefaults.standard.object(forKey: DefaultsKey.cursor(table)) as? Date
    }

    private func saveCursor(_ date: Date?, for table: String) {
        guard let date else { return }
        UserDefaults.standard.set(date, forKey: DefaultsKey.cursor(table))
    }

    private func pullLocations(_ dataSource: RemoteInventoryDataSource) async throws {
        let rows = try await dataSource.fetchLocations(since: cursor(for: "locations"))
        guard !rows.isEmpty else { return }

        for row in rows {
            let local = try fetchLocation(id: row.id)
            if row.deletedAt != nil {
                if let local {
                    // 로컬 cascade 삭제 전 하위 사진 파일 정리
                    for item in local.items {
                        if let path = item.photoPath { PhotoFileStore.delete(relativePath: path) }
                    }
                    context.delete(local)
                }
                continue
            }
            if let local {
                guard row.updatedAt > local.updatedAt else { continue }
                local.name = row.name
                local.updatedAt = row.updatedAt
                local.needsSync = false
            } else {
                let location = Location(name: row.name)
                location.id = row.id
                location.createdAt = row.createdAt
                location.updatedAt = row.updatedAt
                location.needsSync = false
                context.insert(location)
            }
        }
        try saveOrRollback()
        saveCursor(rows.map(\.updatedAt).max(), for: "locations")
    }

    private func pullContainers(_ dataSource: RemoteInventoryDataSource) async throws {
        let rows = try await dataSource.fetchContainers(since: cursor(for: "containers"))
        guard !rows.isEmpty else { return }

        // 커서는 "연속으로 적용에 성공한 행"까지만 전진 — 스킵된 행이
        // 다음 pull에서 다시 조회되도록 보장 (rows는 updated_at 오름차순)
        var newCursor: Date?
        var blocked = false

        for row in rows {
            let local = try fetchContainer(id: row.id)
            if row.deletedAt != nil {
                if let local { context.delete(local) }
                if !blocked { newCursor = row.updatedAt }
                continue
            }
            // 소속 Location이 로컬에 없으면 스킵 (커서를 여기 멈춰 재조회 보장)
            guard let locationID = row.locationID,
                  let location = try fetchLocation(id: locationID) else {
                blocked = true
                continue
            }

            if let local {
                guard row.updatedAt > local.updatedAt else { continue }
                local.name = row.name
                local.location = location
                local.updatedAt = row.updatedAt
                local.needsSync = false
            } else {
                let container = Container(name: row.name, location: location)
                container.id = row.id
                container.createdAt = row.createdAt
                container.updatedAt = row.updatedAt
                container.needsSync = false
                context.insert(container)
            }
            if !blocked { newCursor = row.updatedAt }
        }
        try saveOrRollback()
        saveCursor(newCursor, for: "containers")
    }

    private func pullItems(_ dataSource: RemoteInventoryDataSource, userID: UUID) async throws {
        let rows = try await dataSource.fetchItems(since: cursor(for: "items"))
        guard !rows.isEmpty else { return }

        var newCursor: Date?
        var blocked = false

        for row in rows {
            let local = try fetchItem(id: row.id)
            if row.deletedAt != nil {
                if let local {
                    if let path = local.photoPath { PhotoFileStore.delete(relativePath: path) }
                    context.delete(local)
                }
                if !blocked { newCursor = row.updatedAt }
                continue
            }
            guard let locationID = row.locationID,
                  let location = try fetchLocation(id: locationID) else {
                blocked = true
                continue
            }
            let container = try row.containerID.flatMap { try fetchContainer(id: $0) }

            if let local {
                guard row.updatedAt > local.updatedAt else { continue }
                apply(row: row, to: local, location: location, container: container)
            } else {
                let item = Item(name: row.name, location: location, container: container)
                item.id = row.id
                item.createdAt = row.createdAt
                apply(row: row, to: item, location: location, container: container)
                context.insert(item)
            }

            // 사진 다운로드 (로컬에 없을 때만)
            if let photoPath = row.photoPath, !PhotoFileStore.exists(relativePath: photoPath) {
                do {
                    let data = try await dataSource.downloadPhoto(
                        userID: userID, relativePath: photoPath
                    )
                    try PhotoFileStore.write(data: data, relativePath: photoPath)
                } catch {
                    // 사진 실패는 동기화 전체를 막지 않음 (행 데이터는 이미 적용됨)
                    AppLogger.sync.error("사진 다운로드 실패(\(photoPath)): \(error.localizedDescription)")
                }
            }
            if !blocked { newCursor = row.updatedAt }
        }
        try saveOrRollback()
        saveCursor(newCursor, for: "items")
    }

    private func apply(row: RemoteItem, to item: Item, location: Location, container: Container?) {
        item.name = row.name
        item.itemDescription = row.itemDescription
        item.photoPath = row.photoPath
        item.category = row.category
        item.tags = row.tags
        item.purchasedAt = row.purchasedAt
        item.price = row.price
        item.expiresAt = row.expiresAt
        item.warrantyExpiresAt = row.warrantyExpiresAt
        item.barcode = row.barcode
        item.location = location
        item.container = container
        item.updatedAt = row.updatedAt
        item.needsSync = false
    }

    // MARK: - 로컬 조회 헬퍼

    private func fetchLocation(id: UUID) throws -> Location? {
        var descriptor = FetchDescriptor<Location>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func fetchContainer(id: UUID) throws -> Container? {
        var descriptor = FetchDescriptor<Container>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func fetchItem(id: UUID) throws -> Item? {
        var descriptor = FetchDescriptor<Item>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
