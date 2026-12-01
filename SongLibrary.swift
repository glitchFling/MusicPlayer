import AVFoundation
import Combine
import Foundation
import UIKit

@MainActor
public final class SongLibrary: ObservableObject {
    public static let shared = SongLibrary()

    public enum LibraryError: LocalizedError, Identifiable {
        case accessDenied
        case unsupportedFormat
        case importFailed
        case exportFailed
        case backupSongConflict(String)

        public var id: String { errorDescription ?? "library-error" }
        public var errorDescription: String? {
            switch self {
            case .accessDenied: return "Music file access was denied. Choose the file again to continue."
            case .unsupportedFormat: return "That file could not be read as audio. Try an MP3, M4A, WAV, or AIFF file."
            case .importFailed: return "The music file could not be copied into the library."
            case .exportFailed: return "The selected songs could not be prepared for sharing."
            case .backupSongConflict(let title): return "The backup contains different audio for the existing song “\(title)”. No songs were replaced."
            }
        }
    }

    @Published public private(set) var songs: [Song] = []
    @Published public var lastError: LibraryError?

    private let fileManager = FileManager.default
    private let directory: URL
    private let artworkDirectory: URL
    private let manifestURL: URL

    init() {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        directory = support.appendingPathComponent("Songs", isDirectory: true)
        artworkDirectory = directory.appendingPathComponent("Artwork", isDirectory: true)
        manifestURL = directory.appendingPathComponent("manifest.json")
        loadManifest()
    }

    func clearLoadedData() {
        songs = []
        lastError = nil
    }

    /// Imports a song and returns the newly-created `Song`, or `nil` on failure.
    @discardableResult
    public func importSong(from pickedURL: URL) async -> Song? {
        do { return try await importFile(from: pickedURL, requiresSecurityScope: true) }
        catch { lastError = error as? LibraryError ?? .importFailed; return nil }
    }

    @discardableResult
    func importLocalSong(from url: URL, title: String? = nil) async -> Song? {
        do { return try await importFile(from: url, requiresSecurityScope: false, title: title) }
        catch { lastError = error as? LibraryError ?? .importFailed; return nil }
    }

    func importFile(from pickedURL: URL, requiresSecurityScope: Bool, title: String? = nil) async throws -> Song {
        let hasAccess = pickedURL.startAccessingSecurityScopedResource()
        defer { if hasAccess { pickedURL.stopAccessingSecurityScopedResource() } }
        guard hasAccess || !requiresSecurityScope else { throw LibraryError.accessDenied }

        do { _ = try AVAudioFile(forReading: pickedURL) }
        catch { throw LibraryError.unsupportedFormat }

        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            try fileManager.createDirectory(at: artworkDirectory, withIntermediateDirectories: true)
            let asset = AVAsset(url: pickedURL)
            let metadata = (try? await asset.load(.commonMetadata)) ?? []
            let artistItem = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .commonIdentifierArtist).first
            let artist = try? await artistItem?.load(.stringValue)
            let artworkItem = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .commonIdentifierArtwork).first
            let artworkData = try? await artworkItem?.load(.dataValue)
            let title = title ?? pickedURL.deletingPathExtension().lastPathComponent
            if let existing = songs.first(where: {
                $0.title == title && fileManager.contentsEqual(atPath: $0.fileURL.path, andPath: pickedURL.path)
            }) {
                return existing
            }

            let id = UUID()
            let destination = directory.appendingPathComponent("\(id.uuidString).\(pickedURL.pathExtension)")
            try fileManager.copyItem(at: pickedURL, to: destination)
            let artworkURL = cacheArtwork(artworkData ?? nil, id: id)

            let song = Song(id: id, title: title, artist: artist ?? nil, fileURL: destination, artworkURL: artworkURL)
            let updated = [song] + songs
            do {
                try writeManifest(updated)
            } catch {
                try? fileManager.removeItem(at: destination)
                if let artworkURL { try? fileManager.removeItem(at: artworkURL) }
                throw error
            }
            songs = updated
            return song
        } catch {
            throw LibraryError.importFailed
        }
    }

    nonisolated public static func exportArchive(for songs: [Song], named name: String, in directory: URL? = nil) throws -> URL {
        let fileManager = FileManager.default
        let staging = fileManager.temporaryDirectory.appendingPathComponent("SongExport-\(UUID().uuidString)", isDirectory: true)
        let archiveURL = (directory ?? fileManager.temporaryDirectory).appendingPathComponent(sanitizedName(name))
        let archiveStaging = archiveURL.deletingLastPathComponent()
            .appendingPathComponent("SongArchive-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? fileManager.removeItem(at: staging)
            try? fileManager.removeItem(at: archiveStaging)
        }
        do {
            try fileManager.createDirectory(at: staging, withIntermediateDirectories: true)
            var usedNames = Set<String>()
            for song in songs {
                let base = sanitizedName(song.title)
                let ext = song.fileURL.pathExtension
                var candidate = ext.isEmpty ? base : "\(base).\(ext)"
                var suffix = 2
                while usedNames.contains(candidate.precomposedStringWithCanonicalMapping.lowercased()) {
                    candidate = ext.isEmpty ? "\(base)-\(suffix)" : "\(base)-\(suffix).\(ext)"
                    suffix += 1
                }
                usedNames.insert(candidate.precomposedStringWithCanonicalMapping.lowercased())
                try fileManager.copyItem(at: song.fileURL, to: staging.appendingPathComponent(candidate))
            }
            try fileManager.createDirectory(at: archiveStaging, withIntermediateDirectories: false)
            let stagedArchive = archiveStaging.appendingPathComponent(archiveURL.lastPathComponent)
            var coordinatorError: NSError?
            var copyResult: Result<Void, Error>?
            NSFileCoordinator().coordinate(readingItemAt: staging, options: .forUploading, error: &coordinatorError) { url in
                copyResult = Result { try fileManager.copyItem(at: url, to: stagedArchive) }
            }
            if let coordinatorError { throw coordinatorError }
            guard let copyResult else { throw LibraryError.exportFailed }
            try copyResult.get()
            if fileManager.fileExists(atPath: archiveURL.path) {
                _ = try fileManager.replaceItemAt(archiveURL, withItemAt: stagedArchive)
            } else {
                try fileManager.moveItem(at: stagedArchive, to: archiveURL)
            }
            return archiveURL
        } catch {
            throw LibraryError.exportFailed
        }
    }

    nonisolated static func sanitizedName(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:*?\"<>|").union(.controlCharacters)
        let cleaned = name.components(separatedBy: invalid).joined(separator: "-")
        let trimmed = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed == "." || trimmed == ".." ? "Untitled" : trimmed
    }

    func restoreBackupSongs(_ snapshots: [SuperPresetSong]) throws -> [Song] {
        guard !snapshots.isEmpty else { return [] }
        try fileManager.createDirectory(at: artworkDirectory, withIntermediateDirectories: true)
        var newSongs: [Song] = []
        var newFiles: [URL] = []
        var restored: [Song] = []

        do {
            for snapshot in snapshots {
                if let existing = songs.first(where: {
                    $0.id == snapshot.id && fileManager.fileExists(atPath: $0.fileURL.path)
                }) {
                    let localAudio = try Data(contentsOf: existing.fileURL, options: .mappedIfSafe)
                    guard localAudio == snapshot.audioData else {
                        throw LibraryError.backupSongConflict(snapshot.title)
                    }
                    restored.append(existing)
                    continue
                }

                let filename = UUID().uuidString
                let audio = directory.appendingPathComponent(filename + "." + snapshot.fileExtension)
                newFiles.append(audio)
                try snapshot.audioData.write(to: audio, options: .atomic)
                _ = try AVAudioFile(forReading: audio)

                var artwork: URL?
                if let data = snapshot.artworkData {
                    let url = artworkDirectory.appendingPathComponent(filename + ".jpg")
                    newFiles.append(url)
                    try data.write(to: url, options: .atomic)
                    artwork = url
                }
                let song = Song(id: snapshot.id, title: snapshot.title, artist: snapshot.artist,
                                fileURL: audio, artworkURL: artwork)
                newSongs.append(song)
                restored.append(song)
            }

            if !newSongs.isEmpty {
                let newIDs = Set(newSongs.map(\.id))
                let updated = newSongs + songs.filter { !newIDs.contains($0.id) }
                try writeManifest(updated)
                songs = updated
            }
            return restored
        } catch {
            for url in newFiles { try? fileManager.removeItem(at: url) }
            throw error
        }
    }

    public func remove(_ song: Song) {
        try? fileManager.removeItem(at: song.fileURL)
        if let artworkURL = song.artworkURL { try? fileManager.removeItem(at: artworkURL) }
        songs.removeAll { $0.id == song.id }
        persist()
    }

    private func cacheArtwork(_ data: Data?, id: UUID) -> URL? {
        guard let data, let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.85) else { return nil }
        let url = artworkDirectory.appendingPathComponent("\(id.uuidString).jpg")
        do { try jpeg.write(to: url, options: .atomic); return url } catch { return nil }
    }

    private func loadManifest() {
        guard let data = try? Data(contentsOf: manifestURL), let stored = try? JSONDecoder().decode([Song].self, from: data) else { return }
        songs = stored.compactMap { song in
            guard let audio = resolveLibraryFile(song.fileURL, in: directory) else { return nil }
            let artwork = song.artworkURL.flatMap { resolveLibraryFile($0, in: artworkDirectory) }
            return Song(id: song.id, title: song.title, artist: song.artist,
                        fileURL: audio, artworkURL: artwork, dateAdded: song.dateAdded)
        }
        if songs != stored { persist() }
    }

    private func resolveLibraryFile(_ url: URL, in folder: URL) -> URL? {
        guard url.isFileURL else { return nil }
        if fileManager.fileExists(atPath: url.path) { return url }
        guard url.deletingLastPathComponent().lastPathComponent == folder.lastPathComponent else { return nil }
        let relocated = folder.appendingPathComponent(url.lastPathComponent)
        return fileManager.fileExists(atPath: relocated.path) ? relocated : nil
    }

    private func writeManifest(_ songs: [Song]) throws {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(songs).write(to: manifestURL, options: .atomic)
    }

    private func persist() {
        try? writeManifest(songs)
    }
}
