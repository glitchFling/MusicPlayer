import AVFoundation
import Combine
import Foundation

// MARK: - Data model

struct SuperPresetSong: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    let title: String
    let artist: String?
    let audioData: Data
    let artworkData: Data?
    let fileExtension: String
}

extension SuperPresetSong {
    var hasSafeFileExtension: Bool {
        fileExtension.utf8.allSatisfy { byte in
            (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte)
        }
    }
}

struct SuperPreset: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let name: String
    let speed: Float
    let reverb: Float
    let currentSongID: UUID?
    let currentTime: TimeInterval
    let songs: [SuperPresetSong]
    let timestamp: Date

    var hasFinitePlaybackSettings: Bool { speed.isFinite && reverb.isFinite && currentTime.isFinite }
}

// MARK: - Error type

enum SuperPresetError: LocalizedError {
    case loadFailed(String)
    case saveFailed(String)
    case applyFailed(String)
    case invalidFile

    var errorDescription: String? {
        switch self {
        case .loadFailed(let msg): return "Could not read super preset: \(msg)"
        case .saveFailed(let msg): return "Could not save super preset: \(msg)"
        case .applyFailed(let msg): return "Could not apply super preset: \(msg)"
        case .invalidFile: return "That file is not a valid .sprst super preset."
        }
    }
}

// MARK: - Store

@MainActor
final class SuperPresetStore: ObservableObject {
    static let shared = SuperPresetStore()

    @Published private(set) var presets: [SuperPreset] = []

    private let fileManager = FileManager.default
    private let directory: URL
    private let libraryDirectory: URL

    private init() {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        directory = documents
            .appendingPathComponent("MusicPlayer", isDirectory: true)
            .appendingPathComponent("Super Presets", isDirectory: true)
        libraryDirectory = documents
            .appendingPathComponent("MusicPlayer", isDirectory: true)
            .appendingPathComponent("Library", isDirectory: true)
        reload()
    }

    // MARK: - Listing

    func reload() {
        guard let files = try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else {
            presets = []
            return
        }
        presets = files
            .filter { $0.pathExtension.lowercased() == "sprst" }
            .compactMap { try? Data(contentsOf: $0) }
            .compactMap { try? PropertyListDecoder().decode(SuperPreset.self, from: $0) }
            .filter(\.hasFinitePlaybackSettings)
            .sorted { $0.timestamp > $1.timestamp }
    }

    // MARK: - Saving

    func save(name: String, speed: Float, reverb: Float, currentSong: Song?, currentTime: TimeInterval, sessionSongs: [Song]) throws {
        let sanitizedName = Self.sanitized(name)
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SuperPresetError.saveFailed("Preset name is empty.")
        }
        let destination = directory.appendingPathComponent(sanitizedName + ".sprst")
        guard !fileManager.fileExists(atPath: destination.path) else {
            throw SuperPresetError.saveFailed("A Super Preset already uses that filename. Choose a different name.")
        }

        var snapshotSongs: [SuperPresetSong] = []
        snapshotSongs.reserveCapacity(sessionSongs.count)

        for song in sessionSongs {
            guard let audioData = try? Data(contentsOf: song.fileURL, options: .mappedIfSafe),
                  !audioData.isEmpty else {
                throw SuperPresetError.saveFailed("The audio for “\(song.title)” could not be read.")
            }
            let artworkData: Data? = song.artworkURL.flatMap { try? Data(contentsOf: $0) }
            let ext = song.fileURL.pathExtension
            snapshotSongs.append(SuperPresetSong(
                id: song.id,
                title: song.title,
                artist: song.artist,
                audioData: audioData,
                artworkData: artworkData,
                fileExtension: ext
            ))
        }

        let preset = SuperPreset(
            id: UUID(),
            name: name,
            speed: speed,
            reverb: reverb,
            currentSongID: currentSong?.id,
            currentTime: currentTime,
            songs: snapshotSongs,
            timestamp: .now
        )

        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try PropertyListEncoder().encode(preset)
        try data.write(to: destination, options: .atomic)
        reload()
    }

    // MARK: - Applying

    private func extractSongs(from preset: SuperPreset, into folder: URL) throws -> [Song] {
        guard Set(preset.songs.map(\.id)).count == preset.songs.count,
              preset.songs.allSatisfy({ $0.hasSafeFileExtension && !$0.audioData.isEmpty }) else {
            throw SuperPresetError.invalidFile
        }
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        return try preset.songs.map { song in
            let baseURL = folder.appendingPathComponent(song.id.uuidString)
            let audioURL = song.fileExtension.isEmpty ? baseURL : baseURL.appendingPathExtension(song.fileExtension)
            try song.audioData.write(to: audioURL, options: .atomic)
            _ = try AVAudioFile(forReading: audioURL)

            let artworkURL = try song.artworkData.map { data in
                let url = baseURL.appendingPathExtension("artwork.jpg")
                try data.write(to: url, options: .atomic)
                return url
            }
            return Song(id: song.id, title: song.title, artist: song.artist,
                        fileURL: audioURL, artworkURL: artworkURL)
        }
    }

    /// Applies a Super Preset: replaces the session songs, loads the current song at position,
    /// and returns the speed/reverb values to apply.
    @discardableResult
    func apply(
        _ preset: SuperPreset,
        to session: SessionModel,
        player: MusicPlayer,
        speed: inout Float,
        reverb: inout Float
    ) throws -> (songs: [Song], currentSongID: UUID?) {
        guard preset.hasFinitePlaybackSettings else { throw SuperPresetError.invalidFile }
        guard !preset.songs.isEmpty else { throw SuperPresetError.applyFailed("No songs in this super preset.") }

        let folder = libraryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        var applied = false
        defer { if !applied { try? fileManager.removeItem(at: folder) } }
        let restoredSongs: [Song]
        do {
            restoredSongs = try extractSongs(from: preset, into: folder)
        } catch {
            throw SuperPresetError.applyFailed("Could not restore song files: \(error.localizedDescription)")
        }

        guard let first = restoredSongs.first else {
            throw SuperPresetError.applyFailed("No songs could be restored.")
        }
        let savedTrack = restoredSongs.first { $0.id == preset.currentSongID }
        guard player.load(savedTrack ?? first) else {
            throw SuperPresetError.applyFailed("The restored track could not start playback.")
        }

        applied = true
        session.replaceAll(with: restoredSongs)
        speed = min(max(preset.speed, 0.10), 2)
        reverb = min(max(preset.reverb, 0), 100)

        if savedTrack != nil, preset.currentTime > 0 {
            player.seek(to: min(preset.currentTime, player.duration))
        }

        return (restoredSongs, preset.currentSongID)
    }

    // MARK: - External loading (for deep links)

    func loadExternalPreset(from url: URL) throws -> SuperPreset {
        guard url.pathExtension.lowercased() == "sprst" else { throw SuperPresetError.invalidFile }
        let data = try Data(contentsOf: url)
        let preset = try PropertyListDecoder().decode(SuperPreset.self, from: data)
        guard preset.hasFinitePlaybackSettings else { throw SuperPresetError.invalidFile }
        return preset
    }

    // MARK: - Helpers

    func delete(_ preset: SuperPreset) throws {
        try fileManager.removeItem(at: fileURL(for: preset))
        reload()
    }

    func fileURL(for preset: SuperPreset) -> URL {
        directory.appendingPathComponent(Self.sanitized(preset.name) + ".sprst")
    }

    func presetsDirectoryURL() -> URL { directory }
    func libraryDirectoryURL() -> URL { libraryDirectory }

    private static func sanitized(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:*?\"<>|")
        let cleaned = name.components(separatedBy: invalid).joined(separator: "-").trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "Untitled" : cleaned
    }
}
