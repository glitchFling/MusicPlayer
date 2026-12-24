/// A description
import SwiftUI

struct PlayerView: View {
    @Environment(\.deckTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var player: MusicPlayer
    @ObservedObject var session: SessionModel
    @ObservedObject var accents: ArtworkAccentStore
    @ObservedObject var favorites: FavoritesStore
    let refreshFavorites: () async -> Void
    @ObservedObject private var presetStore = PresetStore.shared
    @ObservedObject private var superPresetStore = SuperPresetStore.shared
    @Binding var playbackMode: PlaybackMode
    @Binding var speed: Float
    @Binding var reverbAmount: Float
    @Binding var isSelecting: Bool
    @Binding var isScrubbing: Bool
    @Binding var scrubTime: TimeInterval

    let nextPlaybackMode: () -> PlaybackMode
    let skipToPrevious: () -> Void
    let skipToNext: () -> Void
    let playRandomSong: () -> Void
    let exportSongs: ([Song], String?) -> Void

    @State private var showingPresets = false
    @State private var presetName = ""
    @State private var showingSavePreset = false
    @State private var savePresetAfterDismissal = false
    @State private var overwritePreset: PresetStore.Preset?
    @State private var presetError: String?
    @State private var favoriteError: String?
    @State private var showingSuperPresets = false
    @State private var showingSaveSuperPreset = false
    @State private var saveSuperPresetAfterDismissal = false
    @State private var superPresetName = ""
    @State private var applyingSuperPreset: SuperPreset?
    @State private var showSuperPresetWarning = false
    @State private var superPresetError: String?
    @State private var showingSuperPresetError = false
    @State private var superPresetErrorMessage = ""
#if MUSICPLAYER_ADDONS
    @State private var showingLoudnessSheet = false
#endif

    private var isPlaying: Bool { player.playbackState == .playing }
    private var accent: Color { theme.accent }
    private var wallpaper: some View {
        NowPlayingAtmosphere(
            primary: theme.isArtworkDerived ? accents.palette.accent : accent,
            secondary: accent
        )
    }

    private var controlGradient: LinearGradient {
        LinearGradient(
            colors: [accents.palette.average.opacity(0.44), accents.palette.average.opacity(0.25)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        ZStack {
            wallpaper
            VStack(spacing: 0) {
                playerHeader
                ScrollView {
                    VStack(spacing: 22) {
                        artworkAndDetails
                        primaryTransport
                        progressView
                        secondaryControls
                        soundControls
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .alert("Favorite unavailable", isPresented: Binding(
            get: { favoriteError != nil },
            set: { if !$0 { favoriteError = nil } }
        )) {
            Button("OK") { favoriteError = nil }
        } message: {
            Text(favoriteError ?? "")
        }
        .onChange(of: speed) { player.setSpeed($0) }
        .onChange(of: reverbAmount) { player.setReverb(amount: $0) }
        .sheet(isPresented: $showingPresets, onDismiss: {
            guard savePresetAfterDismissal else { return }
            savePresetAfterDismissal = false
            presetName = ""
            showingSavePreset = true
        }) { presetsSheet }
        .alert("Save preset", isPresented: $showingSavePreset) {
            TextField("Preset name", text: $presetName)
            Button("SAVE") { savePreset() }
            Button("CANCEL", role: .cancel) {}
        }
        .alert("Overwrite preset?", isPresented: Binding(get: { overwritePreset != nil }, set: { if !$0 { overwritePreset = nil } })) {
            Button("OVERWRITE", role: .destructive) {
                if let preset = overwritePreset { writePreset(preset, replacingExisting: true) }
            }
            Button("CANCEL", role: .cancel) { overwritePreset = nil }
        } message: { Text("A preset with this name already exists.") }
        .alert("Preset unavailable", isPresented: Binding(get: { presetError != nil }, set: { if !$0 { presetError = nil } })) {
            Button("OK") { presetError = nil }
        } message: { Text(presetError ?? "") }
        .alert("Save Super Preset", isPresented: $showingSaveSuperPreset) {
            TextField("Super Preset name", text: $superPresetName)
            Button("SAVE") { saveSuperPreset() }
            Button("CANCEL", role: .cancel) {}
        }
        .alert("Apply Super Preset?", isPresented: $showSuperPresetWarning) {
            Button("APPLY", role: .destructive) { confirmApplySuperPreset() }
            Button("CANCEL", role: .cancel) { applyingSuperPreset = nil }
        } message: {
            Text("WARNING: applying this .sprst will overwrite your current playlist.")
        }
        .alert("Super Preset error", isPresented: Binding(get: { superPresetError != nil }, set: { if !$0 { superPresetError = nil } })) {
            Button("OK") { superPresetError = nil }
        } message: { Text(superPresetError ?? "") }
        .sheet(isPresented: $showingSuperPresets, onDismiss: {
            guard saveSuperPresetAfterDismissal else { return }
            saveSuperPresetAfterDismissal = false
            superPresetName = ""
            showingSaveSuperPreset = true
        }) { superPresetsSheet }
#if MUSICPLAYER_ADDONS
        .sheet(isPresented: $showingLoudnessSheet) {
            if let song = player.currentSong {
                SongLoudnessSheet(song: song)
            }
        }
#endif
    }

    private var playerHeader: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Label("Library", systemImage: "chevron.left")
                    .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                    .foregroundStyle(Color.deckBone)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(theme.background.opacity(0.82), in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(accent.opacity(0.56), lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to library")
            Spacer()
            if let song = player.currentSong {
                favoriteButton(for: song)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 6)
    }

    private var artworkAndDetails: some View {
        VStack(spacing: 14) {
            ArtworkView(url: player.currentSong?.artworkURL, size: 240, glow: .cover, tint: accent)
            VStack(spacing: 5) {
                HStack(spacing: 6) {
                    Text("NOW PLAYING").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(2).foregroundColor(accent)
#if MUSICPLAYER_ADDONS
                    if let current = player.currentSong {
                        Button {
                            showingLoudnessSheet = true
                        } label: {
                            Image(systemName: VolumeWarningService.shared.isLoud(current.id) ? "exclamationmark.triangle.fill" : "exclamationmark.triangle")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(VolumeWarningService.shared.isLoud(current.id) ? .red : .deckBone.opacity(0.45))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Volume Warning decibel status")
                    }
#endif
                }
                Text(player.currentSong?.title ?? "Select a tape to begin")
                    .font(.system(.title2, design: .serif))
                    .foregroundColor(.deckBone)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text(player.currentSong?.artist ?? (isPlaying ? "PLAYING" : "READY")).font(.system(size: 11, design: .monospaced)).foregroundColor(.deckBone.opacity(0.62)).lineLimit(1)
            }
        }
    }

    private func favoriteButton(for song: Song) -> some View {
        let isFavorite = favorites.contains(song)
        return Button {
            Task {
                do {
                    try await favorites.toggle(song)
                    await refreshFavorites()
                } catch {
                    favoriteError = error.localizedDescription
                }
            }
        } label: {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 44, height: 44)
                .background(theme.surface, in: Circle())
                .overlay { Circle().strokeBorder(theme.border, lineWidth: 1) }
        }
        .buttonStyle(.plain)
        .disabled(favorites.isSaving)
        .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
        .accessibilityIdentifier("toggle-song-favorite")
    }

    private var primaryTransport: some View {
        HStack(spacing: 18) {
            Button { skipToPrevious() } label: { Image(systemName: "backward.fill") }
                .buttonStyle(DeckIconButtonStyle(accentColor: accent))
                .accessibilityLabel("Previous song")
            Button { if player.currentSong == nil { playRandomSong() } else if isPlaying { player.pause() } else { player.play() } } label: { Image(systemName: isPlaying ? "pause.fill" : "play.fill") }
                .buttonStyle(GradientIconButtonStyle(gradient: controlGradient))
                .accessibilityLabel(isPlaying ? "Pause playback" : "Play playback")
            Button { skipToNext() } label: { Image(systemName: "forward.fill") }
                .buttonStyle(DeckIconButtonStyle(accentColor: accent))
                .accessibilityLabel("Next song")
        }
    }

    private var progressView: some View {
        VStack(spacing: 4) {
            Slider(
                value: Binding(
                    get: { isScrubbing ? scrubTime : player.currentTime },
                    set: { time in
                        if isScrubbing { scrubTime = time } else { player.seek(to: time) }
                    }
                ),
                in: 0...max(player.duration, 0.01),
                onEditingChanged: { editing in
                    if editing { scrubTime = player.currentTime } else { player.seek(to: scrubTime) }
                    isScrubbing = editing
                }
            )
            .tint(accent)
            .disabled(player.duration <= 0)
            .accessibilityLabel("Playback position")
            .accessibilityValue("\(formatTime(isScrubbing ? scrubTime : player.currentTime)) of \(formatTime(player.duration))")
            HStack { Text(formatTime(player.currentTime)); Spacer(); Text(formatTime(player.duration)) }.font(.system(size: 10, design: .monospaced)).foregroundColor(.deckBone.opacity(0.55))
        }
    }

    private var secondaryControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button { playbackMode = nextPlaybackMode() } label: { Label(playbackMode.title, systemImage: playbackMode.icon) }
                    .buttonStyle(DeckButtonStyle(accent: true, accentColor: accent))
                    .accessibilityLabel("Playback mode: \(playbackMode.title)")
                Menu {
                    Button("Share Current Song") { if let current = player.currentSong { exportSongs([current], nil) } }
                    Button("Select Songs to Share") { isSelecting = true }
                    Button("Share All Songs") { exportSongs(session.songs, "SongArchive.zip") }
                } label: {
                    Label("EXPORT", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(DeckButtonStyle())
                .disabled(session.songs.isEmpty)
            }
            HStack(spacing: 10) {
                Button {
                    showingPresets = true
                } label: {
                    PresetButtonLabel("Presets", symbol: "slider.horizontal.3")
                }
                Spacer(minLength: 0)
                Button {
                    presetName = ""
                    showingSavePreset = true
                } label: {
                    PresetButtonLabel("Save Preset", symbol: "slider.horizontal.3", showsPlus: true)
                }
                Spacer(minLength: 0)
                Button {
                    showingSuperPresets = true
                } label: {
                    PresetButtonLabel("Super Presets", symbol: "square.stack.3d.up")
                }
                Spacer(minLength: 0)
                Button {
                    superPresetName = ""
                    showingSaveSuperPreset = true
                } label: {
                    PresetButtonLabel("Save Super Preset", symbol: "square.stack.3d.up", showsPlus: true)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var soundControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Text("SPEED").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2).foregroundColor(.deckBone.opacity(0.55)); Spacer(); Text("\(speed, specifier: "%.2fx")").font(.system(.body, design: .monospaced)).foregroundColor(accent) }
            Slider(value: $speed, in: 0.10...2, step: 0.01).tint(accent)
                .accessibilityLabel("Playback speed")
                .accessibilityValue(Text("\(speed, specifier: "%.2f") times"))
            HStack { Text("REVERB").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(2).foregroundColor(.deckBone.opacity(0.55)); Spacer(); Text("\(reverbAmount, specifier: "%.0f%%")").font(.system(.body, design: .monospaced)).foregroundColor(accent) }
            Slider(value: $reverbAmount, in: 0...100, step: 1).tint(accent)
                .accessibilityLabel("Reverb")
                .accessibilityValue(Text("\(reverbAmount, specifier: "%.0f") percent"))
        }
    }

    private var presetsSheet: some View {
        NavigationStack {
            ZStack {
                wallpaper
                if presetStore.presets.isEmpty {
                    presetEmptyState("No presets saved yet.", buttonTitle: "Save Preset") {
                        savePresetAfterDismissal = true
                        showingPresets = false
                    }
                } else {
                    List(presetStore.presets) { preset in
                        Button { apply(preset) } label: {
                            HStack {
                                Text(preset.name)
                                Spacer()
                                Text("\(preset.speed, specifier: "%.2fx")")
                                    .foregroundStyle(Color.deckBone.opacity(0.55))
                            }
                        }
                        .listRowBackground(theme.surface)
                    }
                    .scrollContentBackground(.hidden)
                    .foregroundStyle(Color.deckBone)
                }
            }
            .navigationTitle("Presets")
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("DONE") { showingPresets = false }
                }
            }
            .task { presetStore.reload() }
        }
        .tint(accent)
    }

    private func presetEmptyState(_ message: String, buttonTitle: String, save: @escaping () -> Void) -> some View {
        VStack(spacing: 16) {
            Text(message)
                .font(.system(.headline, design: .serif))
                .foregroundStyle(Color.deckBone)
            Button(buttonTitle, action: save)
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Color.deckCharcoal)
        }
        .multilineTextAlignment(.center)
        .padding(24)
    }

    private func savePreset() {
        let name = presetName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let preset = PresetStore.Preset(name: name, speed: speed, reverb: reverbAmount)
        if PresetStore.shared.contains(preset) {
            overwritePreset = preset
        } else {
            writePreset(preset)
        }
    }

    private func writePreset(_ preset: PresetStore.Preset, replacingExisting: Bool = false) {
        do {
            try PresetStore.shared.save(preset, replacingExisting: replacingExisting)
            showingPresets = true
            overwritePreset = nil
        } catch {
            presetError = error.localizedDescription
        }
    }
    private func apply(_ preset: PresetStore.Preset) { speed = preset.speed; reverbAmount = preset.reverb; showingPresets = false }
    private func formatTime(_ time: TimeInterval) -> String { guard time.isFinite else { return "0:00" }; let total = max(0, Int(time.rounded(.down))); return "\(total / 60):\(String(format: "%02d", total % 60))" }

    private func saveSuperPreset() {
        let name = superPresetName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        do {
            try SuperPresetStore.shared.save(
                name: name,
                speed: speed,
                reverb: reverbAmount,
                currentSong: player.currentSong,
                currentTime: player.currentTime,
                sessionSongs: session.songs
            )
            showingSaveSuperPreset = false
            showingSuperPresets = true
        } catch { superPresetError = error.localizedDescription }
    }

    private func applySuperPreset(_ preset: SuperPreset) {
        applyingSuperPreset = preset
        showSuperPresetWarning = true
    }

    private func confirmApplySuperPreset() {
        guard let preset = applyingSuperPreset else { return }
        do {
            try SuperPresetStore.shared.apply(preset, to: session, player: player, speed: &speed, reverb: &reverbAmount)
            applyingSuperPreset = nil
            showingSuperPresets = false
        } catch {
            superPresetError = error.localizedDescription
            applyingSuperPreset = nil
        }
    }

    private var superPresetsSheet: some View {
        NavigationStack {
            ZStack {
                wallpaper
                if superPresetStore.presets.isEmpty {
                    presetEmptyState("No super presets saved yet.", buttonTitle: "Save Super Preset") {
                        saveSuperPresetAfterDismissal = true
                        showingSuperPresets = false
                    }
                } else {
                    List {
                        ForEach(superPresetStore.presets) { preset in
                            Button { applySuperPreset(preset) } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(preset.name)
                                            .font(.system(.body, design: .serif))
                                            .foregroundColor(.deckBone)
                                        Text("\(preset.songs.count) songs \u{00B7} \(preset.speed, specifier: "%.2fx") \u{00B7} \(preset.reverb, specifier: "%.0f%%") reverb")
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundColor(.deckBone.opacity(0.55))
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(.deckBone.opacity(0.35))
                                }
                            }
                            .listRowBackground(theme.surface)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    do {
                                        try superPresetStore.delete(preset)
                                    } catch {
                                        superPresetErrorMessage = error.localizedDescription
                                        showingSuperPresetError = true
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Super Presets")
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("DONE") { showingSuperPresets = false }
                }
            }
            .task { superPresetStore.reload() }
            .alert("Could not delete Super Preset", isPresented: $showingSuperPresetError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(superPresetErrorMessage)
            }
        }
        .tint(accent)
    }
}

private struct PresetButtonLabel: View {
    @Environment(\.deckTheme) private var theme
    let title: LocalizedStringKey
    let symbol: String
    let showsPlus: Bool

    init(_ title: LocalizedStringKey, symbol: String, showsPlus: Bool = false) {
        self.title = title
        self.symbol = symbol
        self.showsPlus = showsPlus
    }

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 19, weight: .medium))
            .foregroundStyle(Color.deckBone)
            .frame(width: 44, height: 44)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8).strokeBorder(theme.border, lineWidth: 1)
            }
            .overlay(alignment: .topTrailing) {
                if showsPlus {
                    Image(systemName: "plus")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(theme.background)
                        .frame(width: 14, height: 14)
                        .background(theme.accent, in: Circle())
                        .overlay { Circle().strokeBorder(theme.surface, lineWidth: 1) }
                        .padding(3)
                }
            }
            .contentShape(Rectangle())
            .accessibilityLabel(Text(title))
    }
}

struct GradientIconButtonStyle: ButtonStyle {
    @Environment(\.deckTheme) private var theme
    let gradient: LinearGradient
    func makeBody(configuration: Configuration) -> some View {
        let scale: CGFloat
        switch configuration.isPressed {
        case true:  scale = 0.92
        case false: scale = 1
        }
        return configuration.label
            .font(.system(size: 18, weight: .semibold))
            .foregroundColor(.white)
            .frame(width: 64, height: 64)
            .background(gradient)
            .background(theme.background)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
            .scaleEffect(scale)
    }
}
