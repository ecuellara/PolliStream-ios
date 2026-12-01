import Foundation
import Observation

struct FavoriteEntry: Codable, Identifiable, Hashable {
    let id: String
    let kind: MediaKind
    let mediaID: String
    let title: String
    let subtitle: String?
    let posterURL: String?

    static func identifier(kind: MediaKind, mediaID: String) -> String {
        "\(kind.rawValue)-\(mediaID)"
    }
}

struct WatchEntry: Codable, Identifiable, Hashable {
    let id: String
    let kind: MediaKind
    let streamID: String
    let episodeID: String?
    let seriesID: String?
    let title: String
    let subtitle: String?
    let posterURL: String?
    let containerExtension: String
    var position: Double
    var duration: Double
    var updatedAt: Date

    var progressFraction: Double {
        guard duration > 0 else { return 0 }
        return min(max(position / duration, 0), 1)
    }

    var isFinished: Bool {
        guard duration > 0 else { return false }
        return position / duration >= 0.95
    }

    var timeLeftLabel: String {
        guard duration > position else { return "" }
        let remaining = Int(duration - position)
        if remaining >= 3600 {
            return "\(remaining / 3600) h \(remaining % 3600 / 60) min restantes"
        }
        return "\(max(remaining / 60, 1)) min restantes"
    }
}

/// Historial y favoritos. Se guardan como JSON en Application Support:
/// sin dependencias, sin migraciones y fácil de inspeccionar.
@MainActor
@Observable
final class LibraryStore {
    private(set) var progress: [WatchEntry] = []
    private(set) var favorites: [FavoriteEntry] = []

    private let fileURL: URL?
    private var lastPersist = Date.distantPast

    private struct Snapshot: Codable {
        var progress: [WatchEntry]
        var favorites: [FavoriteEntry]
    }

    init() {
        fileURL = LibraryStore.storageURL()
        load()
    }

    // MARK: - Consultas

    func continueWatching(limit: Int = 12) -> [WatchEntry] {
        progress
            .filter { !$0.isFinished && $0.position > 5 }
            .sorted { $0.updatedAt > $1.updatedAt }
            .prefix(limit)
            .map { $0 }
    }

    func position(for item: PlaybackItem) -> Double {
        progress.first { $0.id == entryID(for: item) }?.position ?? 0
    }

    func isFavorite(kind: MediaKind, mediaID: String) -> Bool {
        let id = FavoriteEntry.identifier(kind: kind, mediaID: mediaID)
        return favorites.contains { $0.id == id }
    }

    // MARK: - Mutaciones

    func updateProgress(item: PlaybackItem, position: Double, duration: Double) {
        guard !item.isLive, position.isFinite, position >= 0 else { return }

        let entry = WatchEntry(
            id: entryID(for: item),
            kind: item.kind,
            streamID: item.streamID,
            episodeID: item.episodeID,
            seriesID: item.seriesID,
            title: item.title,
            subtitle: item.subtitle,
            posterURL: item.posterURL?.absoluteString,
            containerExtension: item.containerExtension,
            position: position,
            duration: duration.isFinite ? duration : 0,
            updatedAt: Date()
        )

        if let index = progress.firstIndex(where: { $0.id == entry.id }) {
            let previous = progress[index]
            // Evita reescrituras cuando el reproductor repite el mismo segundo.
            if abs(previous.position - position) < 1, previous.id == entry.id { return }
            progress[index] = entry
        } else {
            progress.append(entry)
        }

        persistIfNeeded(force: false)
    }

    func markFinished(item: PlaybackItem) {
        guard let index = progress.firstIndex(where: { $0.id == entryID(for: item) }) else {
            return
        }
        progress[index].position = progress[index].duration
        progress[index].updatedAt = Date()
        persistIfNeeded(force: true)
    }

    func removeProgress(id: String) {
        progress.removeAll { $0.id == id }
        persistIfNeeded(force: true)
    }

    func toggleFavorite(kind: MediaKind, mediaID: String, title: String, subtitle: String?, posterURL: URL?) {
        let id = FavoriteEntry.identifier(kind: kind, mediaID: mediaID)
        if let index = favorites.firstIndex(where: { $0.id == id }) {
            favorites.remove(at: index)
        } else {
            favorites.append(
                FavoriteEntry(
                    id: id,
                    kind: kind,
                    mediaID: mediaID,
                    title: title,
                    subtitle: subtitle,
                    posterURL: posterURL?.absoluteString
                )
            )
        }
        persistIfNeeded(force: true)
    }

    func clearAll() {
        progress = []
        favorites = []
        persistIfNeeded(force: true)
    }

    // MARK: - Persistencia

    private func entryID(for item: PlaybackItem) -> String {
        "\(item.kind.rawValue)-\(item.streamID)-\(item.episodeID ?? "main")"
    }

    private func persistIfNeeded(force: Bool) {
        let now = Date()
        guard force || now.timeIntervalSince(lastPersist) > 10 else { return }
        lastPersist = now
        guard let fileURL else { return }
        let snapshot = Snapshot(progress: progress, favorites: favorites)
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private func load() {
        guard let fileURL,
              let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            return
        }
        progress = snapshot.progress
        favorites = snapshot.favorites
    }

    private static func storageURL() -> URL? {
        guard let base = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) else { return nil }

        let directory = base.appendingPathComponent("PolliStream", isDirectory: true)
        if !FileManager.default.fileExists(atPath: directory.path) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory.appendingPathComponent("library.json")
    }
}
