import Combine
import CryptoKit
import Foundation

private actor FavoriteFiles {
    private struct Record: Encodable {
        let name: String
        let type: String
        let artist: String?
        let sha256: String
        let dateAdded: Date
        let version = 1
    }

    private var hashes: [URL: String] = [:]

    private func folder() throws -> URL {
        try FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("MusicPlayer", isDirectory: true)
            .appendingPathComponent("Favorites", isDirectory: true)
    }

    func load() throws -> Set<String> {
        let directory = try folder()
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        return Set(files.filter { $0.pathExtension == "0xid" }.map { $0.deletingPathExtension().lastPathComponent })
    }

    func digest(for url: URL) throws -> String {
        if let hash = hashes[url] { return hash }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        var sha = SHA256()
        while let data = try file.read(upToCount: 1_048_576), !data.isEmpty {
            try Task.checkCancellation()
            sha.update(data: data)
        }
        let hash = sha.finalize().map { String(format: "%02x", $0) }.joined()
        hashes[url] = hash
        return hash
    }

    func toggle(_ song: Song) throws -> (hash: String, isFavorite: Bool) {
        let hash = try digest(for: song.fileURL)
        let directory = try folder()
        let file = directory.appendingPathComponent(hash).appendingPathExtension("0xid")
        let manager = FileManager.default
        if manager.fileExists(atPath: file.path) {
            try manager.removeItem(at: file)
            return (hash, false)
        }
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        let record = Record(name: song.title, type: song.fileURL.pathExtension.lowercased(),
                            artist: song.artist, sha256: hash, dateAdded: .now)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(record).write(to: file, options: .atomic)
        return (hash, true)
    }
}

@MainActor
final class FavoritesStore: ObservableObject {
    @Published private var favorites: Set<String> = []
    @Published private var songHashes: [URL: String] = [:]
    @Published private(set) var isSaving = false
    private let files = FavoriteFiles()
    private var loaded = false

    func contains(_ song: Song) -> Bool {
        songHashes[song.fileURL].map { favorites.contains($0) } ?? false
    }

    func refresh(_ songs: [Song]) async {
        if !loaded, !isSaving, let saved = try? await files.load(), !loaded, !isSaving {
            favorites = saved
            loaded = true
        }
        for song in songs {
            guard !Task.isCancelled, !favorites.isEmpty else { return }
            if songHashes[song.fileURL] == nil,
               let hash = try? await files.digest(for: song.fileURL),
               !Task.isCancelled {
                songHashes[song.fileURL] = hash
            }
        }
    }

    func toggle(_ song: Song) async throws {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        if !loaded {
            favorites = try await files.load()
            loaded = true
        }
        let result = try await files.toggle(song)
        songHashes[song.fileURL] = result.hash
        if result.isFavorite {
            favorites.insert(result.hash)
        } else {
            favorites.remove(result.hash)
        }
    }
}
