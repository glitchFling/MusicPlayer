import Combine
import Foundation

@MainActor
final class PresetStore: ObservableObject {
    struct Preset: Identifiable, Codable, Equatable, Sendable {
        let name: String
        let speed: Float
        let reverb: Float
        var id: String { name }
        var hasFinitePlaybackSettings: Bool { speed.isFinite && reverb.isFinite }
    }

    static let shared = PresetStore()
    @Published private(set) var presets: [Preset] = []
    private let fileManager = FileManager.default
    private let directory: URL

    private init() {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        directory = documents
            .appendingPathComponent("MusicPlayer", isDirectory: true)
            .appendingPathComponent("Presets", isDirectory: true)
        migratePrivatePresetsIfNeeded()
        reload()
    }

    private func migratePrivatePresetsIfNeeded() {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MusicPlayer", isDirectory: true)
            .appendingPathComponent("Presets", isDirectory: true)
        guard let files = try? fileManager.contentsOfDirectory(at: support, includingPropertiesForKeys: nil) else { return }
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        for source in files where source.pathExtension == "prst" {
            let destination = directory.appendingPathComponent(source.lastPathComponent)
            guard !fileManager.fileExists(atPath: destination.path) else { continue }
            try? fileManager.copyItem(at: source, to: destination)
        }
    }

    func presetsDirectoryURL() -> URL { directory }

    func reload() {
        guard let files = try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else { presets = []; return }
        presets = files.filter { $0.pathExtension == "prst" }
            .compactMap { try? Data(contentsOf: $0) }
            .compactMap { try? PropertyListDecoder().decode(Preset.self, from: $0) }
            .filter(\.hasFinitePlaybackSettings)
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func loadExternalPreset(from url: URL) throws -> Preset {
        guard url.pathExtension.lowercased() == "prst" else { throw PresetError.invalidFile }
        let data = try Data(contentsOf: url)
        let preset = try PropertyListDecoder().decode(Preset.self, from: data)
        guard preset.hasFinitePlaybackSettings else { throw PresetError.invalidFile }
        return preset
    }

    enum PresetError: LocalizedError {
        case invalidFile
        case filenameInUse
        var errorDescription: String? {
            switch self {
            case .invalidFile: return "That file is not a valid MusicPlayer .prst preset."
            case .filenameInUse: return "A preset already uses that filename."
            }
        }
    }

    func contains(_ preset: Preset) -> Bool {
        fileManager.fileExists(atPath: fileURL(for: preset).path)
    }

    func save(_ preset: Preset, replacingExisting: Bool = false) throws {
        guard preset.hasFinitePlaybackSettings else { throw PresetError.invalidFile }
        guard replacingExisting || !contains(preset) else { throw PresetError.filenameInUse }
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try PropertyListEncoder().encode(preset)
        try data.write(to: fileURL(for: preset), options: .atomic)
        reload()
    }

    func fileURL(for preset: Preset) -> URL {
        directory.appendingPathComponent(Self.sanitized(preset.name) + ".prst")
    }

    private static func sanitized(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:*?\"<>|")
        let cleaned = name.components(separatedBy: invalid).joined(separator: "-").trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "Untitled" : cleaned
    }
}
