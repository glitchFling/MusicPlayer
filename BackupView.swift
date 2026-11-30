import SwiftUI
import UniformTypeIdentifiers

private extension UTType {
    static let musicPlayerBackup = UTType(exportedAs: "app.musicplayer.vxmusic", conformingTo: .data)
}

private enum BackupScope: String, CaseIterable, Codable, Sendable {
    case superPresets = "Super Presets"
    case presets = "Presets"
    case all = "All (session library included)"
}

private enum BackupError: LocalizedError {
    case invalidBackup
    case unsupportedVersion
    case duplicatePresetDestination
    case unreadableSong(String)

    var errorDescription: String? {
        switch self {
        case .invalidBackup: return "Choose a valid MusicPlayer .vxmusic backup."
        case .unsupportedVersion: return "This backup version is unsupported. Check for a MusicPlayer update."
        case .duplicatePresetDestination: return "This backup contains presets that would save to the same filename."
        case .unreadableSong(let title): return "The audio for “\(title)” could not be read. No backup was created."
        }
    }
}

private struct MusicPlayerBackup: Codable, Sendable {
    let version: Int
    let scope: BackupScope
    let presets: [PresetStore.Preset]?
    let superPresets: [SuperPreset]?
    let session: [SuperPresetSong]?

    init(
        scope: BackupScope,
        presets: [PresetStore.Preset]?,
        superPresets: [SuperPreset]?,
        songs: [Song]?,
        onSongRead: @Sendable (Int) async -> Void
    ) async throws {
        version = 1
        self.scope = scope
        self.presets = presets
        self.superPresets = superPresets
        if let songs {
            var snapshots: [SuperPresetSong] = []
            snapshots.reserveCapacity(songs.count)
            for (index, song) in songs.enumerated() {
                guard let audio = try? Data(contentsOf: song.fileURL, options: .mappedIfSafe),
                      !audio.isEmpty else {
                    throw BackupError.unreadableSong(song.title)
                }
                let artwork = song.artworkURL.flatMap { try? Data(contentsOf: $0, options: .mappedIfSafe) }
                snapshots.append(SuperPresetSong(
                    id: song.id,
                    title: song.title,
                    artist: song.artist,
                    audioData: audio,
                    artworkData: artwork,
                    fileExtension: song.fileURL.pathExtension
                ))
                await onSongRead(index + 1)
            }
            session = snapshots
        } else {
            session = nil
        }
    }

    func encoded() throws -> Data {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return try encoder.encode(self)
    }

    static func read(from url: URL) throws -> Self {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        return try decode(Data(contentsOf: url, options: .mappedIfSafe))
    }

    static func decode(_ data: Data) throws -> Self {
        let decoder = PropertyListDecoder()
        struct Header: Decodable { let version: Int }
        guard let header = try? decoder.decode(Header.self, from: data) else { throw BackupError.invalidBackup }
        guard header.version == 1 else { throw BackupError.unsupportedVersion }
        guard let backup = try? decoder.decode(Self.self, from: data),
              (backup.presets != nil) == (backup.scope != .superPresets),
              (backup.superPresets != nil) == (backup.scope != .presets),
              (backup.session != nil) == (backup.scope == .all),
              (backup.presets ?? []).allSatisfy(\.hasFinitePlaybackSettings),
              (backup.superPresets ?? []).allSatisfy(\.hasFinitePlaybackSettings),
              (backup.session ?? []).allSatisfy({ $0.hasSafeFileExtension && !$0.audioData.isEmpty }),
              Set((backup.session ?? []).map(\.id)).count == (backup.session?.count ?? 0),
              (backup.superPresets ?? []).allSatisfy({ $0.songs.allSatisfy(\.hasSafeFileExtension) }) else {
            throw BackupError.invalidBackup
        }
        return backup
    }

    func encodePresetsForRestore() throws -> (presets: [Data], superPresets: [Data]) {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return (try (presets ?? []).map { try encoder.encode($0) },
                try (superPresets ?? []).map { try encoder.encode($0) })
    }

    @MainActor
    func restore(presetData: (presets: [Data], superPresets: [Data])) throws {
        let presetStore = PresetStore.shared
        let superPresetStore = SuperPresetStore.shared
        let fileManager = FileManager.default
        var previousFiles: [URL: PreviousPresetFile] = [:]

        let presetURLs = (presets ?? []).map { presetStore.fileURL(for: $0) }
        let superPresetURLs = (superPresets ?? []).map { superPresetStore.fileURL(for: $0) }
        let destinationPaths = (presetURLs + superPresetURLs).map { $0.standardizedFileURL.path }
        guard Set(destinationPaths).count == destinationPaths.count else {
            throw BackupError.duplicatePresetDestination
        }
        let presetFiles = zip(presetURLs, presetData.presets)
        let superPresetFiles = zip(superPresetURLs, presetData.superPresets)

        do {
            for (url, data) in Array(presetFiles) + Array(superPresetFiles) {
                try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                if previousFiles[url] == nil {
                    previousFiles[url] = fileManager.fileExists(atPath: url.path)
                        ? .existing(try Data(contentsOf: url, options: .mappedIfSafe)) : .missing
                }
                try data.write(to: url, options: .atomic)
            }
            if let session {
                let model = SessionModel.shared
                let restoredSongs = try SongLibrary.shared.restoreBackupSongs(session)
                model.replaceAll(with: restoredSongs)
            }
        } catch {
            for (url, previous) in previousFiles {
                switch previous {
                case .existing(let data): try? data.write(to: url, options: .atomic)
                case .missing: try? fileManager.removeItem(at: url)
                }
            }
            throw error
        }
        if presets != nil { presetStore.reload() }
        if superPresets != nil { superPresetStore.reload() }
    }

    private enum PreviousPresetFile {
        case existing(Data)
        case missing
    }
}

private struct BackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.musicPlayerBackup]
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw BackupError.invalidBackup }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

private struct BackupLoadingScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let title: String
    let progress: Double?

    private let brass = Color(red: 0.81, green: 0.64, blue: 0.40)
    private let ember = Color(red: 0.80, green: 0.38, blue: 0)
    private let track = Color(red: 0.82, green: 0.86, blue: 0.93)

    var body: some View {
        ViewThatFits(in: .vertical) {
            panel
            ScrollView {
                panel
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            ZStack {
                Color(white: 0.16)
                RadialGradient(
                    colors: [ember.opacity(0.24), .clear],
                    center: .topLeading,
                    startRadius: 24,
                    endRadius: 420
                )
                LinearGradient(
                    colors: [.clear, .deckCharcoal.opacity(0.82)],
                    startPoint: .center,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea()
        }
        .accessibilityElement(children: .contain)
    }

    private var panel: some View {
        VStack(spacing: 22) {
            Image(systemName: "externaldrive")
                .font(.system(.title2, weight: .medium))
                .foregroundStyle(brass)
                .frame(width: 60, height: 60)
                .background(brass.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
                .overlay {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(brass.opacity(0.32), lineWidth: 1)
                }
                .accessibilityHidden(true)

            Text(title)
                .font(.system(.title, design: .serif, weight: .semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(brass)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            if let progress {
                progressDisplay(min(max(progress, 0), 1))
            } else {
                ProgressView()
                    .controlSize(.large)
                    .tint(brass)
                    .accessibilityLabel("Backup operation in progress")
            }
        }
        .padding(24)
        .frame(maxWidth: 360)
        .background(Color.deckCharcoal.opacity(0.72), in: RoundedRectangle(cornerRadius: 26))
        .overlay {
            RoundedRectangle(cornerRadius: 26)
                .strokeBorder(brass.opacity(0.24), lineWidth: 1)
        }
        .frame(maxWidth: .infinity)
    }

    private func progressDisplay(_ progress: Double) -> some View {
        VStack(spacing: 14) {
            GeometryReader { geometry in
                Capsule()
                    .fill(track)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(LinearGradient(colors: [ember, brass], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geometry.size.width * CGFloat(progress))
                    }
            }
            .frame(height: 12)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: progress)
            .accessibilityHidden(true)

            Text(progress, format: .percent.precision(.fractionLength(0)))
                .font(.system(.largeTitle, design: .monospaced, weight: .medium).monospacedDigit())
                .foregroundStyle(Color.deckBone)
                .accessibilityLabel("Backup progress")
                .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
        }
    }
}

@MainActor
struct BackupView: View {
    @State private var exportDocument: BackupDocument?
    @State private var pendingImport: MusicPlayerBackup?
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var confirmingImport = false
    @State private var showingResult = false
    @State private var resultMessage = ""
    @State private var loadingTitle: String?
    @State private var progress: Double?

    var body: some View {
        List {
            Menu {
                ForEach(BackupScope.allCases, id: \.self) { scope in
                    Button(scope.rawValue) { Task { await export(scope) } }
                }
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
            .listRowBackground(Color.deckGraphite)

            Button {
                showingImporter = true
            } label: {
                Label("Import", systemImage: "square.and.arrow.down")
            }
            .listRowBackground(Color.deckGraphite)
        }
        .scrollContentBackground(.hidden)
        .background(Color.deckCharcoal.ignoresSafeArea())
        .foregroundColor(.deckBone)
        .tint(.deckBrass)
        .disabled(loadingTitle != nil)
        .accessibilityHidden(loadingTitle != nil)
        .overlay {
            if let loadingTitle {
                BackupLoadingScreen(title: loadingTitle, progress: progress)
            }
        }
        .toolbar(loadingTitle == nil ? .visible : .hidden, for: .navigationBar)
        .navigationTitle("Backup")
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(
            isPresented: $showingExporter,
            document: exportDocument,
            contentType: .musicPlayerBackup,
            defaultFilename: "MusicPlayer Backup"
        ) { result in
            exportDocument = nil
            if case .failure(let error) = result { report(error.localizedDescription) }
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.musicPlayerBackup]) { result in
            Task { await readBackup(result) }
        }
        .confirmationDialog("Import MusicPlayer Backup?", isPresented: $confirmingImport, titleVisibility: .visible) {
            Button("Import", role: .destructive) { Task { await restore() } }
            Button("Cancel", role: .cancel) { pendingImport = nil }
        } message: {
            Text(pendingImport?.scope == .all
                 ? "Matching presets and the current session queue will be replaced. Songs already in your library are kept."
                 : "Presets in the backup replace matching presets on this device.")
        }
        .alert("Backup", isPresented: $showingResult) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(resultMessage)
        }
    }

    private func export(_ scope: BackupScope) async {
        guard loadingTitle == nil else { return }
        loadingTitle = "Backing Up…"
        let presets = scope == .superPresets ? nil : PresetStore.shared.presets
        let superPresets = scope == .presets ? nil : SuperPresetStore.shared.presets
        let songs = scope == .all ? SessionModel.shared.songs : nil
        let songCount = songs?.count ?? 0
        progress = songCount > 0 ? 0 : nil
        do {
            let data = try await Task.detached(priority: .userInitiated) {
                let backup = try await MusicPlayerBackup(
                    scope: scope, presets: presets, superPresets: superPresets, songs: songs
                ) { completed in
                    await MainActor.run { self.progress = Double(completed) / Double(max(1, songCount)) }
                }
                await MainActor.run {
                    self.loadingTitle = "Preparing Backup File…"
                    self.progress = nil
                }
                return try backup.encoded()
            }.value
            finishLoading()
            exportDocument = BackupDocument(data: data)
            showingExporter = true
        } catch {
            finishLoading()
            report(error.localizedDescription)
        }
    }

    private func readBackup(_ result: Result<URL, Error>) async {
        guard loadingTitle == nil else { return }
        do {
            let url = try result.get()
            loadingTitle = "Reading Backup…"
            pendingImport = try await Task.detached(priority: .userInitiated) {
                try MusicPlayerBackup.read(from: url)
            }.value
            finishLoading()
            confirmingImport = true
        } catch {
            finishLoading()
            report(error.localizedDescription)
        }
    }

    private func restore() async {
        guard loadingTitle == nil, let backup = pendingImport else { return }
        pendingImport = nil
        loadingTitle = "Restoring Backup…"
        do {
            let presetData = try await Task.detached(priority: .userInitiated) {
                try backup.encodePresetsForRestore()
            }.value
            try backup.restore(presetData: presetData)
            finishLoading()
            report("Backup imported.")
        } catch {
            finishLoading()
            report(error.localizedDescription)
        }
    }

    private func finishLoading() {
        loadingTitle = nil
        progress = nil
    }

    private func report(_ message: String) {
        resultMessage = message
        showingResult = true
    }
}
