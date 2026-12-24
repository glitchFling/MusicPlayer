import SwiftUI
import UniformTypeIdentifiers

enum PlaybackMode: String, CaseIterable {
    case repeatOne
    case repeatAll
    case shuffle

    var title: String {
        switch self {
        case .repeatOne: return "LOOP"
        case .repeatAll: return "SEQUENCE"
        case .shuffle: return "SHUFFLE"
        }
    }

    var icon: String {
        switch self {
        case .repeatOne: return "repeat.1"
        case .repeatAll: return "repeat"
        case .shuffle: return "shuffle"
        }
    }
}

struct ContentView: View {
    let restart: () -> Void

    private enum Screen: Hashable { case player, playlists }
    @State private var navigation = NavigationPath()
    @StateObject private var player = MusicPlayer()
    @StateObject private var artworkAccent = ArtworkAccentStore()
    @StateObject private var favorites = FavoritesStore()
    @AppStorage(DeckTheme.syncPreference) private var syncWithArtwork = false
#if DEBUG
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
#endif
    @ObservedObject private var library = SongLibrary.shared
    @ObservedObject private var session = SessionModel.shared
#if MUSICPLAYER_ADDONS
    @ObservedObject private var virtualList = VirtualListStore.shared
#endif
    @State private var playbackMode: PlaybackMode = .shuffle
    @State private var playHistory: [Song] = []
    @State private var playlistQueue: SongSession<Song>?
    @State private var isSelecting = false
    @State private var selectedSongIDs: Set<UUID> = []
    @State private var shareItem: SharePayload?
    @State private var shareDirectory: URL?
    @State private var isExporting = false
    @State private var speed: Float = 1

    private struct SharePayload: Identifiable {
        let id = UUID()
        let url: URL
    }

    private var selectedSongs: [Song] {
        session.songs.filter { selectedSongIDs.contains($0.id) }
    }
    @State private var reverbAmount: Float = 0
    @State private var showingImporter = false
    @State private var isScrubbing = false
    @State private var scrubTime: TimeInterval = 0
    @State private var showingSettings = false
#if MUSICPLAYER_ADDONS
    @State private var showingNewPlaylist = false
    @State private var newPlaylistName = ""
    @AppStorage("virtuallist_enabled") private var virtualListEnabled = false
#endif
    @State private var showingClearAllConfirmation = false
    @State private var isImportingAudio = false
    @State private var importCompleted = 0
    @State private var importTotal = 0
#if MUSICPLAYER_ADDONS
    @State private var loudSongToConfirm: Song?
    @State private var loudSongPlaylist: [Song]?
    @State private var showingLoudSongConfirmation = false
    @State private var showingAutoSkipAlert = false
    @State private var autoSkippedSongTitle = ""
#endif

    private var nextPlaybackMode: PlaybackMode {
        guard let index = PlaybackMode.allCases.firstIndex(of: playbackMode) else { return .shuffle }
        return PlaybackMode.allCases[(index + 1) % PlaybackMode.allCases.count]
    }

    private var isPlaying: Bool { player.playbackState == .playing }

    private var importTypes: [UTType] {
        var types: [UTType] = [.audio, .mp3, .mpeg4Audio, .wav, .aiff]
#if MUSICPLAYER_ADDONS
        types.append(.archive)
#endif
        return types
    }

    private var theme: DeckTheme { syncWithArtwork ? artworkAccent.palette.theme : .standard }

    private var favoriteSongsToCheck: [Song] {
        player.currentSong.map { [$0] + session.songs } ?? session.songs
    }

    var body: some View {
        NavigationStack(path: $navigation) {
            ZStack {
                theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                        NavigationLink(value: Screen.player) {
                            Label("MP3 PLAYER", systemImage: "music.note.list")
                        }
                        .buttonStyle(DeckButtonStyle(accent: true))
                        NavigationLink(value: Screen.playlists) {
                            Label("PLAYLISTS", systemImage: "music.note.list")
                        }
                        .buttonStyle(DeckButtonStyle())
                        .accessibilityIdentifier("open-playlists")
                        Button { showingImporter = true } label: {
                            Label("IMPORT MUSIC", systemImage: "tray.and.arrow.up.fill")
                        }
                        .buttonStyle(DeckButtonStyle())
#if MUSICPLAYER_ADDONS
                        Button { showingImporter = true } label: {
                            Label("IMPORT ZIP", systemImage: "shippingbox")
                        }
                        .buttonStyle(DeckButtonStyle(accent: true))
                        .disabled(isImportingAudio)
#endif
                        libraryList
                    }
                    .padding(24)
                }
            }
            .navigationDestination(for: Screen.self) { screen in
                switch screen {
                case .player:
                    PlayerView(
                        player: player,
                        session: session,
                        accents: artworkAccent,
                        favorites: favorites,
                        refreshFavorites: { await favorites.refresh(favoriteSongsToCheck) },
                        playbackMode: $playbackMode,
                        speed: $speed,
                        reverbAmount: $reverbAmount,
                        isSelecting: $isSelecting,
                        isScrubbing: $isScrubbing,
                        scrubTime: $scrubTime,
                        nextPlaybackMode: { nextPlaybackMode },
                        skipToPrevious: skipToPrevious,
                        skipToNext: skipToNext,
                        playRandomSong: playRandomSong,
                        exportSongs: { songs, archiveName in exportSongs(songs, archiveName: archiveName) }
                    )
                case .playlists:
                    PlaylistsView { songs, start in
                        requestPlaySong(start, playlist: songs)
                    }
                }
            }
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: importTypes, allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls):
                importTotal = urls.count
                importCompleted = 0
                isImportingAudio = !urls.isEmpty
                Task {
                    for url in urls {
                        defer { importCompleted += 1 }
#if MUSICPLAYER_ADDONS
                        if url.pathExtension.lowercased() == "zip" {
                            await importZIP(url)
                            continue
                        }
#endif
                        if let song = await library.importSong(from: url) {
                            session.addToSession(song)
                        }
                    }
                    await MainActor.run {
                        isImportingAudio = false
#if MUSICPLAYER_ADDONS
                        if VolumeWarningService.shared.isEnabled {
                            VolumeWarningService.shared.scanCurrentSessionIfNeeded()
                        }
#endif
                    }
                }
            case .failure: library.lastError = .accessDenied
            }
        } .disabled(isImportingAudio)
        .overlay {
            if isImportingAudio {
                ZStack {
                    theme.background.opacity(0.82).ignoresSafeArea()
                    ProgressView(value: Double(importCompleted), total: Double(max(1, importTotal))) {
                        Text("Importing audio…")
                    } currentValueLabel: {
                        Text("\(importCompleted) of \(importTotal) selected files")
                            .monospacedDigit()
                    }
                    .tint(theme.accent)
                    .foregroundStyle(Color.deckBone)
                    .padding(20)
                    .frame(maxWidth: 300)
                    .accessibilityAddTraits(.updatesFrequently)
                }
            }
        }

        .sheet(item: $shareItem, onDismiss: cleanUpShare) { payload in
            ShareSheet(items: [payload.url]) {
                shareItem = nil
            }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationStack {
                SettingsView(clearAllData: resetAppData)
            }
        }
        .overlay {
            if isExporting {
                ProgressView("Preparing export…")
                    .tint(theme.accent)
                    .padding(24)
                    .background(theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
        .onOpenURL { url in
            handlePresetURL(url)
        }
        .task(id: player.currentSong?.artworkURL) {
            artworkAccent.update(for: player.currentSong)
        }
        .task(id: favoriteSongsToCheck) {
            await favorites.refresh(favoriteSongsToCheck)
        }
#if MUSICPLAYER_ADDONS
        .onAppear {
            VirtualListStore.shared.isEnabled = virtualListEnabled
            if VolumeWarningService.shared.isEnabled {
                VolumeWarningService.shared.scanCurrentSessionIfNeeded()
            }
        }
#endif
        .alert("Clear All Songs?", isPresented: $showingClearAllConfirmation) {
            Button("Clear All", role: .destructive) {
                player.unload()
                playlistQueue = nil
                playHistory.removeAll()
                selectedSongIDs.removeAll()
                isSelecting = false
                isScrubbing = false
                scrubTime = 0
#if MUSICPLAYER_ADDONS
                loudSongToConfirm = nil
#endif
                session.clear()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes every song from the current session. Your imported files and saved playlists are kept.")
        }
#if MUSICPLAYER_ADDONS
        .alert("New Playlist", isPresented: $showingNewPlaylist) {
            TextField("Playlist name", text: $newPlaylistName)
            Button("CREATE") { createPlaylist() }
            Button("CANCEL", role: .cancel) {}
        }
        .alert("Loud Track Warning", isPresented: $showingLoudSongConfirmation) {
            Button("PLAY (25% VOLUME)", role: .destructive) {
                if let song = loudSongToConfirm {
                    player.setVolume(VolumeWarningService.autoVolumeFactor)
                    startPlayback(song, playlist: loudSongPlaylist)
                    loudSongToConfirm = nil
                    loudSongPlaylist = nil
                }
            }
            Button("CANCEL", role: .cancel) {
                loudSongToConfirm = nil
                loudSongPlaylist = nil
            }
        } message: {
            if let song = loudSongToConfirm {
                let peakText = VolumeWarningService.shared.peakDB(for: song.id).map { " (Peak: \(VolumeWarningService.digitalPeakLabel($0)))" } ?? ""
                Text("'\(song.title)' is flagged by VolumeWarning\(peakText). Playback gain will be set to 25%.")
            }
        }
        .alert("Track Auto-Skipped", isPresented: $showingAutoSkipAlert) {
            Button("OK") {}
        } message: {
            Text("'\(autoSkippedSongTitle)' was flagged by VolumeWarning and skipped because Auto-Skip is enabled.")
        }
#endif
        .alert("Playback note", isPresented: errorPresented) {
            Button("OK") {
                library.lastError = nil
                player.lastError = nil
            }
        } message: {
            Text(errorMessage)
        }
        .tint(theme.accent)
        .environment(\.deckTheme, theme)
        .onChange(of: speed) { player.setSpeed($0) }
        .onChange(of: session.songs) { songs in
            let filesByID = Dictionary(uniqueKeysWithValues: songs.map { ($0.id, $0.fileURL) })
            selectedSongIDs.formIntersection(filesByID.keys)
            guard playlistQueue == nil else { return }
            playHistory.removeAll { filesByID[$0.id] != $0.fileURL }
            if let current = player.currentSong, filesByID[current.id] != current.fileURL {
                player.unload()
                isScrubbing = false
                scrubTime = 0
            }
        }
        .onChange(of: player.playbackState) { state in
            guard state == .finished else { return }
            advancePlayback()
        }
    }

    private func cleanUpShare() {
        guard let folder = shareDirectory else { return }
        shareDirectory = nil
        try? FileManager.default.removeItem(at: folder)
    }

    private func resetAppData() throws {
        guard !isImportingAudio, !isExporting, !favorites.isSaving else {
            throw CocoaError(.fileWriteUnknown, userInfo: [
                NSLocalizedDescriptionKey: "Wait for the current import, export, or favorite update to finish."
            ])
        }
#if MUSICPLAYER_ADDONS
        guard !VolumeWarningService.shared.isScanning else {
            throw CocoaError(.fileWriteUnknown, userInfo: [
                NSLocalizedDescriptionKey: "Wait for the current volume scan to finish."
            ])
        }
#endif
        let manager = FileManager.default
        let documents = try manager.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let support = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let caches = try manager.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let appDocuments = documents.appendingPathComponent("MusicPlayer", isDirectory: true)
        let folders = ["Playlists", "Favorites", "Presets", "Super Presets", "Library", "VirtualList"]
            .map { appDocuments.appendingPathComponent($0, isDirectory: true) }
            + [documents.appendingPathComponent("Telemetry", isDirectory: true),
               support.appendingPathComponent("Songs", isDirectory: true),
               support.appendingPathComponent("MusicPlayer", isDirectory: true)
                   .appendingPathComponent("Presets", isDirectory: true),
               caches.appendingPathComponent("DeBlytes", isDirectory: true)]
        let staging = manager.temporaryDirectory.appendingPathComponent("MusicPlayerReset-\(UUID())", isDirectory: true)
        try manager.createDirectory(at: staging, withIntermediateDirectories: false)
        var moved: [(source: URL, staged: URL)] = []
        do {
            for source in folders where manager.fileExists(atPath: source.path) {
                let staged = staging.appendingPathComponent(String(moved.count), isDirectory: true)
                try manager.moveItem(at: source, to: staged)
                moved.append((source, staged))
            }
        } catch {
            for item in moved.reversed() {
                try manager.moveItem(at: item.staged, to: item.source)
            }
            try? manager.removeItem(at: staging)
            throw error
        }
        player.unload()
        library.clearLoadedData()
        session.clear()
        PresetStore.shared.reload()
        SuperPresetStore.shared.reload()
#if MUSICPLAYER_ADDONS
        VirtualListStore.shared.clearLoadedData()
        VolumeWarningService.shared.clearLoadedData()
        DeBlytesService.shared.isEnabled = false
        DeBlytesService.shared.clearCache()
        BetterMusicProcessor.shared.isEnabled = false
        FocusOnMeService.shared.isEnabled = false
        TelemetryAspalt.shared.endSession()
        TelemetryAspalt.shared.isEnabled = true
#endif
        if let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
        }
        defer { restart() }
        try manager.removeItem(at: staging)
    }

    private func exportSongs(_ songs: [Song], archiveName: String?) {
        guard !isExporting, shareDirectory == nil else { return }
        guard !songs.isEmpty else { library.lastError = .exportFailed; return }
        isExporting = true
        Task.detached(priority: .userInitiated) {
            let manager = FileManager.default
            let folder = manager.temporaryDirectory.appendingPathComponent("MusicPlayerShare-\(UUID().uuidString)", isDirectory: true)
            do {
                try manager.createDirectory(at: folder, withIntermediateDirectories: false)
                let url: URL
                if let archiveName {
                    url = try SongLibrary.exportArchive(for: songs, named: archiveName, in: folder)
                } else {
                    let source = songs[0]
                    let name = folder.appendingPathComponent(SongLibrary.sanitizedName(source.title))
                    let ext = source.fileURL.pathExtension
                    let destination = ext.isEmpty ? name : name.appendingPathExtension(ext)
                    try manager.copyItem(at: source.fileURL, to: destination)
                    url = destination
                }
                await MainActor.run {
                    isExporting = false
                    shareDirectory = folder
                    shareItem = SharePayload(url: url)
                }
            } catch {
                try? manager.removeItem(at: folder)
                await MainActor.run {
                    isExporting = false
                    library.lastError = .exportFailed
                }
            }
        }
    }

    private func isSongPlayable(_ song: Song) -> Bool {
#if MUSICPLAYER_ADDONS
        if VolumeWarningService.shared.isEnabled && VolumeWarningService.shared.autoSkip {
            return !VolumeWarningService.shared.isLoud(song.id)
        }
#endif
        return true
    }

    private var playbackSongs: [Song] { playlistQueue?.songs ?? session.songs }

    private func findNextPlayableSong(from currentIndex: Int) -> Song? {
        let songs = playbackSongs
        guard !songs.isEmpty else { return nil }
        let count = songs.count
        for i in 1...count {
            let nextIndex = (currentIndex + i) % count
            let candidate = songs[nextIndex]
            if isSongPlayable(candidate) {
                return candidate
            }
        }
        return nil
    }

    private func findPreviousPlayableSong(from currentIndex: Int) -> Song? {
        let songs = playbackSongs
        guard !songs.isEmpty else { return nil }
        let count = songs.count
        for i in 1...count {
            let prevIndex = (currentIndex - i + count) % count
            let candidate = songs[prevIndex]
            if isSongPlayable(candidate) {
                return candidate
            }
        }
        return nil
    }

    private func requestPlaySong(_ song: Song, playlist: [Song]? = nil) {
#if MUSICPLAYER_ADDONS
        if VolumeWarningService.shared.isEnabled && VolumeWarningService.shared.isLoud(song.id) {
            if VolumeWarningService.shared.autoSkip {
                autoSkippedSongTitle = song.title
                showingAutoSkipAlert = true
                return
            } else {
                loudSongToConfirm = song
                loudSongPlaylist = playlist
                showingLoudSongConfirmation = true
                return
            }
        }
#endif
        player.setVolume(1.0)
        startPlayback(song, playlist: playlist)
    }

    private func startPlayback(_ song: Song, playlist: [Song]?) {
        guard playlist != nil || playlistQueue != nil else {
            playAndRemember(song)
            return
        }
        guard player.load(song) else { return }
        playlistQueue = playlist.map { SongSession(library: $0) }
        if playlist != nil {
            playbackMode = .repeatAll
            var playerPath = NavigationPath()
            playerPath.append(Screen.player)
            navigation = playerPath
        }
        playHistory.removeAll()
    }

    private func playAndRemember(_ song: Song) {
        let previous = player.currentSong
        guard player.load(song), let previous,
              previous.id != song.id || previous.fileURL != song.fileURL else { return }
        playHistory.append(previous)
        if playHistory.count > 20 { playHistory.removeFirst() }
    }

    private func skipToNext() {
        guard let current = player.currentSong else { playRandomSong(); return }
        switch playbackMode {
        case .shuffle: playRandomSong()
        case .repeatOne, .repeatAll:
            guard let index = playbackSongs.firstIndex(where: { $0.id == current.id }) else { return }
            if let nextSong = findNextPlayableSong(from: index) {
                playAndRemember(nextSong)
            }
        }
    }

    private func skipToPrevious() {
        if player.currentTime > 3 { player.seek(to: 0); return }
        while let previous = playHistory.popLast() {
            if isSongPlayable(previous), player.load(previous) {
                return
            }
        }
        guard let current = player.currentSong,
              let index = playbackSongs.firstIndex(where: { $0.id == current.id }),
              let prev = findPreviousPlayableSong(from: index) else { return }
        player.load(prev)
    }

    private func removeSong(_ song: Song) {
        if playlistQueue == nil, player.currentSong?.id == song.id {
            player.pause()
        }
        playHistory.removeAll { $0.id == song.id }
        selectedSongIDs.remove(song.id)
        session.removeFromSession(song)
    }

    private func randomSong(excluding current: Song?) -> Song? {
        if let playlistQueue {
            return playlistQueue.randomSong(excluding: current?.id, eligible: isSongPlayable)
        }
        return session.randomSong(excluding: current?.id, eligible: isSongPlayable)
    }

    private func advancePlayback() {
        guard !playbackSongs.isEmpty else { return }
        switch playbackMode {
        case .repeatOne:
            if let current = player.currentSong {
                if isSongPlayable(current) {
                    player.load(current)
                } else {
                    skipToNext()
                }
            }
        case .repeatAll:
            guard let current = player.currentSong,
                  let index = playbackSongs.firstIndex(where: { $0.id == current.id }) else {
                if let first = playbackSongs.first(where: { isSongPlayable($0) }) {
                    playAndRemember(first)
                }
                return
            }
            if let nextSong = findNextPlayableSong(from: index) {
                playAndRemember(nextSong)
            }
        case .shuffle:
            if let song = randomSong(excluding: player.currentSong) { playAndRemember(song) }
        }
    }

    private func playRandomSong() {
        if let song = randomSong(excluding: player.currentSong) { playAndRemember(song) }
    }

    private var errorPresented: Binding<Bool> {
        Binding(get: { library.lastError != nil || player.lastError != nil }, set: { presented in
            if !presented {
                library.lastError = nil
                player.lastError = nil
            }
        })
    }

    private var errorMessage: String {
        library.lastError?.localizedDescription ?? player.lastError?.localizedDescription ?? "Something went wrong."
    }

    private func handlePresetURL(_ url: URL) {
        let presetURL: URL
        if url.isFileURL {
            guard url.pathExtension.lowercased() == "prst" else { return }
            presetURL = url
        } else {
            guard url.scheme?.lowercased() == "musicplayer",
                  let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  let path = components.percentEncodedPath.removingPercentEncoding else { return }
            let prefix = components.host.flatMap { $0.isEmpty ? nil : "/" + $0 } ?? ""
            let filePath = prefix + path
            guard filePath.hasPrefix("/") else { return }
            presetURL = URL(fileURLWithPath: filePath)
        }
        do {
            let hasAccess = presetURL.startAccessingSecurityScopedResource()
            defer { if hasAccess { presetURL.stopAccessingSecurityScopedResource() } }
            let preset = try PresetStore.shared.loadExternalPreset(from: presetURL)
            speed = min(max(preset.speed, 0.10), 2)
            reverbAmount = min(max(preset.reverb, 0), 100)
        } catch {
            library.lastError = .importFailed
        }
    }

#if MUSICPLAYER_ADDONS
    private func createPlaylist() {
        let name = newPlaylistName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        VirtualListStore.shared.createPlaylist(name: name)
        newPlaylistName = ""
        showingNewPlaylist = false
        loadPlaylistSongs()
    }

    private func loadPlaylistSongs() {
        guard let playlist = VirtualListStore.shared.currentPlaylist else { return }
        let songs = VirtualListStore.shared.resolveSongs(playlist.songIDs, from: library)
        session.replaceAll(with: songs)
    }

    private func importZIP(_ zipURL: URL) async {
        do {
            let hasAccess = zipURL.startAccessingSecurityScopedResource()
            defer { if hasAccess { zipURL.stopAccessingSecurityScopedResource() } }
            let folder = FileManager.default.temporaryDirectory
                .appendingPathComponent("Suitcase-\(UUID().uuidString)", isDirectory: true)
            defer { try? FileManager.default.removeItem(at: folder) }
            let extracted = try await Task.detached(priority: .userInitiated) {
                try SuitcaseService.extractAudio(from: zipURL, into: folder)
            }.value
            for extractedURL in extracted {
                if let song = await library.importLocalSong(from: extractedURL) {
                    await MainActor.run { session.addToSession(song) }
                }
            }
            await MainActor.run {
                if VolumeWarningService.shared.isEnabled {
                    VolumeWarningService.shared.scanCurrentSessionIfNeeded()
                }
            }
        } catch {
            await MainActor.run { library.lastError = .importFailed }
        }
    }
#endif
    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("NIGHT SHIFT").font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(3).foregroundColor(theme.accent)
                Text("Tape deck").font(.system(.largeTitle, design: .serif)).foregroundColor(.deckBone)
            }
            Spacer()
            Button { showingSettings = true } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(DeckIconButtonStyle())
            .frame(width: 42, height: 42)
            .accessibilityLabel("Settings")
            Text("\(session.songs.count, specifier: "%02d") TAPES").font(.system(size: 11, design: .monospaced)).foregroundColor(.deckBone.opacity(0.6))

        }
    }

#if DEBUG
    private func sessionArtworkBanner(for song: Song) -> some View {
        let showsArtwork = isPlaying && player.currentSong?.id == song.id
        return GeometryReader { geometry in
            if showsArtwork {
                ArtworkView(url: song.artworkURL, size: 59.5, topCropWidth: geometry.size.width)
                    .overlay {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(
                                LinearGradient(
                                    colors: [.black.opacity(0.85), .black.opacity(0.48)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    }
                    .mask {
                        LinearGradient(
                            colors: [.clear, .white],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .frame(maxHeight: .infinity)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: showsArtwork)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
#endif

    private var trackInfo: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("NOW PLAYING").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2).foregroundColor(theme.accent)
            HStack(spacing: 14) {
                ArtworkView(url: player.currentSong?.artworkURL, size: 72)
                VStack(alignment: .leading, spacing: 4) {
                    Text(player.currentSong?.title ?? "Select a tape to begin")
                        .font(.system(.title2, design: .serif)).foregroundColor(.deckBone).lineLimit(2)
                    if let artist = player.currentSong?.artist, !artist.isEmpty {
                        Text(artist).font(.system(.subheadline, design: .monospaced)).foregroundColor(.deckBone.opacity(0.65))
                    }
                }
            }
        }
    }

    private func thumbnailGlow(for song: Song) -> ArtworkGlowStyle {
        guard player.currentSong?.id == song.id else { return .idleThumbnail }
        return isPlaying ? .playingThumbnail : .pausedThumbnail
    }

    private var libraryList: some View {
        LazyVStack(alignment: .leading, spacing: 10) {
            HStack {
#if MUSICPLAYER_ADDONS
                if virtualListEnabled && virtualList.hasPlaylists {
                    playlistNavigation
                } else {
                    Text("SESSION").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2).foregroundColor(.deckBone.opacity(0.55))
                }
#else
                Text("SESSION").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2).foregroundColor(.deckBone.opacity(0.55))
#endif
                Spacer()
                Button {
                    showingClearAllConfirmation = true
                } label: {
                    Label("Clear All", systemImage: "trash")
                        .font(.subheadline)
                }
                .tint(theme.accent)
                .disabled(session.songs.isEmpty || isImportingAudio)
            }
            if session.songs.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("No tapes in the session yet.")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.deckBone.opacity(0.5))
                    Text("Import music above to get started.")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.deckBone.opacity(0.35))
                }
                .padding(.vertical, 12)
            }
            ForEach(session.songs) { song in
                    Button {
                        if isSelecting {
                            if selectedSongIDs.contains(song.id) { selectedSongIDs.remove(song.id) } else { selectedSongIDs.insert(song.id) }
                        } else {
                            requestPlaySong(song)
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if isSelecting {
                                Image(systemName: selectedSongIDs.contains(song.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(selectedSongIDs.contains(song.id) ? theme.accent : .deckBone.opacity(0.5))
                                    .accessibilityHidden(true)
                            }
                            HStack(spacing: 5) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(theme.accent)
                                    .opacity(favorites.contains(song) ? 1 : 0)
                                    .accessibilityHidden(true)
                                ArtworkView(
                                    url: song.artworkURL,
                                    size: 42,
                                    glow: thumbnailGlow(for: song),
                                    tint: artworkAccent.color
                                )
                            }
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 4) {
                                        Text(song.title).lineLimit(1)
#if MUSICPLAYER_ADDONS
                                        if VolumeWarningService.shared.isEnabled && VolumeWarningService.shared.isLoud(song.id) {
                                            Image(systemName: "exclamationmark.triangle.fill")
                                                .font(.system(size: 11))
                                                .foregroundColor(.red)
                                        }
#endif
                                    }
                                    if let artist = song.artist, !artist.isEmpty {
                                        Text(artist).font(.system(size: 10, design: .monospaced)).foregroundColor(.deckBone.opacity(0.55)).lineLimit(1)
                                    }
                                }
                                Spacer()
                                if player.currentSong?.id == song.id {
                                    Text(isPlaying ? "PLAYING" : "READY")
                                        .font(.system(size: 10, design: .monospaced))
                                }
                            }
#if DEBUG
                            .padding(.trailing, 6)
                            .background {
                                sessionArtworkBanner(for: song)
                                    .padding(.leading, -10)
                            }
#endif
                        }
                    }
                    .foregroundColor(.deckBone)
                    .accessibilityAddTraits(isSelecting && selectedSongIDs.contains(song.id) ? .isSelected : [])
                    .accessibilityIdentifier("session-song-\(song.id.uuidString)")
                    .accessibilityValue(favorites.contains(song) ? "Favorite" : "")
                    .padding(.vertical, 8)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            removeSong(song)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            removeSong(song)
                        } label: {
                            Label("Remove from Session", systemImage: "trash")
                        }
                    }
                    .overlay(Divider().overlay(theme.border), alignment: .bottom)
                }
                if isSelecting {
                    HStack {
                        Button("CANCEL") {
                            isSelecting = false
                            selectedSongIDs.removeAll()
                        }
                        .buttonStyle(DeckButtonStyle())
                        Button("SHARE \(selectedSongs.count)") {
                            exportSongs(selectedSongs, archiveName: "SongArchive-Selected.zip")
                            isSelecting = false
                            selectedSongIDs.removeAll()
                        }
                        .buttonStyle(DeckButtonStyle(accent: true))
                        .disabled(selectedSongs.isEmpty)
                    }
                }
        }
    }

#if MUSICPLAYER_ADDONS
    private var playlistNavigation: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button { virtualList.moveToPrevious(); loadPlaylistSongs() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                }
                .buttonStyle(DeckIconButtonStyle())
                .frame(width: 36, height: 36)
                .accessibilityLabel("Previous playlist")

                VStack(spacing: 2) {
                    Text("PLAYLIST").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2).foregroundColor(.deckBone.opacity(0.55))
                    if let playlist = virtualList.currentPlaylist {
                        Text(playlist.name)
                            .font(.system(.body, design: .serif))
                            .foregroundColor(.deckBone)
                            .lineLimit(1)
                        Text("\(playlist.songIDs.count) songs")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.deckBone.opacity(0.55))
                    }
                }
                .frame(maxWidth: .infinity)

                Button { virtualList.moveToNext(); loadPlaylistSongs() } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                }
                .buttonStyle(DeckIconButtonStyle())
                .frame(width: 36, height: 36)
                .accessibilityLabel("Next playlist")
            }

            if virtualListEnabled {
                HStack(spacing: 10) {
                    Button("NEW PLAYLIST") { showingNewPlaylist = true }
                        .buttonStyle(DeckButtonStyle())
                    if virtualList.hasPlaylists {
                        Button("DELETE") {
                            if let playlist = virtualList.currentPlaylist {
                                session.clear()
                                virtualList.deletePlaylist(playlist.id)
                            }
                        }
                        .buttonStyle(DeckButtonStyle(accent: true, accentColor: .deckEmber))
                    }
                }
            }
        }
    }
#endif

    }

struct ContentView_Previews: PreviewProvider {
    static var previews: some View { ContentView(restart: {}) }
}
