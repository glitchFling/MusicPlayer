#if MUSICPLAYER_ADDONS
import Combine
import Foundation

// MARK: - DeBlytes Audio Cache

/// Partially loads large audio files so you can save RAM and GPU.
/// Playback slider is disabled until fully downloaded.
@MainActor
public final class DeBlytesService: ObservableObject {
    public static let shared = DeBlytesService()

    @Published public var isEnabled = false
    @Published public var downloadSpeedMBs: Float = 10.0 // 1-50 MB/s configurable

    private let fileManager = FileManager.default
    private var cacheTasks: [UUID: UUID] = [:]

    /// Represents the download state of a cached audio file.
    struct CachedFile {
        let id: UUID
        let sourceURL: URL
        let cacheURL: URL
        let totalSize: UInt64
        let downloadedSize: UInt64
        let isComplete: Bool
    }

    @Published private(set) var cacheProgress: [UUID: Double] = [:] // 0.0 - 1.0

    // MARK: - Cache Management

    /// Returns a cached URL for a song file.
    /// If the file is already fully cached, returns the cache URL immediately.
    /// Otherwise starts a background download and returns nil until complete.
    public func cacheURL(for song: Song) -> URL? {
        guard isEnabled else { return song.fileURL }

        let cacheDir = cacheDirectory()
        let cacheURL = cacheDir.appendingPathComponent("\(song.id.uuidString).cache")
        let metaURL = cacheDir.appendingPathComponent("\(song.id.uuidString).meta")

        // Check if fully cached
        if fileManager.fileExists(atPath: cacheURL.path) {
            let meta = loadMeta(metaURL)
            if meta?.isComplete == true {
                return cacheURL
            }
        }

        // Start caching
        startCaching(song: song, cacheURL: cacheURL, metaURL: metaURL)
        return nil // Not ready yet
    }

    public func isFullyCached(_ songID: UUID) -> Bool {
        let cacheDir = cacheDirectory()
        let metaURL = cacheDir.appendingPathComponent("\(songID.uuidString).meta")
        let cacheURL = cacheDir.appendingPathComponent("\(songID.uuidString).cache")
        return fileManager.fileExists(atPath: cacheURL.path) && loadMeta(metaURL)?.isComplete == true
    }

    public func clearCache() {
        let cacheDir = cacheDirectory()
        try? fileManager.removeItem(at: cacheDir)
        cacheTasks.removeAll()
        cacheProgress.removeAll()
    }

    // MARK: - Private

    private func cacheDirectory() -> URL {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = caches.appendingPathComponent("DeBlytes", isDirectory: true)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func startCaching(song: Song, cacheURL: URL, metaURL: URL) {
        let songID = song.id
        guard cacheTasks[songID] == nil else { return }
        let token = UUID()
        cacheTasks[songID] = token
        cacheProgress[songID] = 0
        let speed = downloadSpeedMBs.isFinite ? min(max(downloadSpeedMBs, 1), 50) : 10
        let bytesPerSecond = Int(speed * 1024 * 1024)
        let sourceURL = song.fileURL
        let stagingURL = cacheURL.appendingPathExtension(token.uuidString + ".partial")

        Task.detached(priority: .background) {
            let manager = FileManager.default
            defer { try? manager.removeItem(at: stagingURL) }
            do {
                let source = try FileHandle(forReadingFrom: sourceURL)
                defer { try? source.close() }
                let totalSize = try source.seekToEnd()
                try source.seek(toOffset: 0)
                try Data().write(to: stagingURL, options: .withoutOverwriting)
                let destination = try FileHandle(forWritingTo: stagingURL)
                defer { try? destination.close() }

                var written: UInt64 = 0
                while let chunk = try source.read(upToCount: bytesPerSecond), !chunk.isEmpty {
                    try destination.write(contentsOf: chunk)
                    written += UInt64(chunk.count)
                    let fraction = Double(written) / Double(max(totalSize, 1))
                    let stillActive = await MainActor.run {
                        guard self.cacheTasks[songID] == token else { return false }
                        self.cacheProgress[songID] = min(fraction, 1)
                        return true
                    }
                    guard stillActive else { return }
                    if written < totalSize {
                        try await Task.sleep(nanoseconds: 1_000_000_000)
                    }
                }

                try destination.close()
                let metaData = try JSONEncoder().encode(CacheMeta(id: songID, isComplete: true, totalSize: written))
                try await MainActor.run {
                    guard self.cacheTasks[songID] == token else { return }
                    if manager.fileExists(atPath: metaURL.path) { try manager.removeItem(at: metaURL) }
                    if manager.fileExists(atPath: cacheURL.path) { try manager.removeItem(at: cacheURL) }
                    try manager.moveItem(at: stagingURL, to: cacheURL)
                    try metaData.write(to: metaURL, options: .atomic)
                    self.cacheTasks.removeValue(forKey: songID)
                    self.cacheProgress[songID] = 1
                }
            } catch {
                await MainActor.run {
                    guard self.cacheTasks[songID] == token else { return }
                    self.cacheTasks.removeValue(forKey: songID)
                    self.cacheProgress.removeValue(forKey: songID)
                }
            }
        }
    }

    private struct CacheMeta: Codable {
        let id: UUID
        let isComplete: Bool
        let totalSize: UInt64
    }

    private func loadMeta(_ url: URL) -> CacheMeta? {
        guard let data = try? Data(contentsOf: url),
              let meta = try? JSONDecoder().decode(CacheMeta.self, from: data) else { return nil }
        return meta
    }
}
#endif
