#if MUSICPLAYER_ADDONS
import AVFoundation
import Combine
import Foundation
import SwiftUI

// MARK: - VolumeWarning Service

/// Scans every decoded sample and flags tracks that meet a digital peak threshold.
final class VolumeWarningService: ObservableObject {
    static let shared = VolumeWarningService()

    // MARK: - Persisted Settings

    @Published var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "volumewarning_enabled")
            if isEnabled {
                reevaluateAllCachedSongs()
                Task { @MainActor in
                    scanCurrentSessionIfNeeded()
                }
            }
        }
    }

    @Published var autoSkip: Bool {
        didSet {
            UserDefaults.standard.set(autoSkip, forKey: "volumewarning_autoskip")
        }
    }

    @Published var autoVolumeLimit: Bool {
        didSet {
            UserDefaults.standard.set(autoVolumeLimit, forKey: "volumewarning_autovolume")
        }
    }

    @Published var thresholdDB: Float {
        didSet {
            UserDefaults.standard.set(Double(thresholdDB), forKey: "volumewarning_threshold")
            reevaluateAllCachedSongs()
        }
    }

    // MARK: - State & Cache

    /// Song IDs that violate the decibel threshold or were manually flagged.
    @Published private(set) var loudSongIDs: Set<UUID> = []

    /// Peak decibel measured for each song (sample-accurate across entire file).
    @Published private(set) var peakDBBySongID: [UUID: Float] = [:]

    /// Scanning progress state.
    @Published private(set) var isScanning: Bool = false
    private var pendingSessionScan = false
    private var manualFlags: [UUID: Bool] = [:]
    @Published private(set) var scanProgress: Double = 0.0
    @Published private(set) var currentScanningTitle: String = ""

    /// Volume scale applied when autoVolumeLimit is triggered (25% volume).
    static let autoVolumeFactor: Float = 0.25

    // MARK: - Keys

    private let loudSongIDsKey = "volumewarning_loud_ids"
    private let peakCacheKey = "volumewarning_peak_cache"

    // MARK: - Initialization

    private init() {
        self.isEnabled = UserDefaults.standard.bool(forKey: "volumewarning_enabled")

        if UserDefaults.standard.object(forKey: "volumewarning_autoskip") != nil {
            self.autoSkip = UserDefaults.standard.bool(forKey: "volumewarning_autoskip")
        } else {
            self.autoSkip = true
        }

        if UserDefaults.standard.object(forKey: "volumewarning_autovolume") != nil {
            self.autoVolumeLimit = UserDefaults.standard.bool(forKey: "volumewarning_autovolume")
        } else {
            self.autoVolumeLimit = true
        }

        let savedThreshold = UserDefaults.standard.double(forKey: "volumewarning_threshold")
        if savedThreshold > 0 {
            self.thresholdDB = Float(savedThreshold)
        } else {
            self.thresholdDB = 85.0 // Stored offset represents −15 dBFS.
        }

        loadPersistedData()
    }

    // MARK: - Decibel Math

    /// Stores dBFS with a 100-point offset for compatibility with saved peaks and thresholds.
    /// Silence and values below −100 dBFS use the stored floor of zero.
    static func amplitudeToDecibels(_ amplitude: Float) -> Float {
        guard amplitude > 0.00001 else { return 0.0 }
        let dbFS = 20.0 * log10(max(amplitude, 0.00001))
        return max(0.0, 100.0 + dbFS)
    }

    static func digitalPeakLabel(_ storedValue: Float) -> String {
        guard storedValue.isFinite else { return "Unavailable" }
        if storedValue <= 0 { return "≤ −100 dBFS" }
        return String(format: "%.0f dBFS", storedValue - 100)
    }

    // MARK: - Sample-Accurate Waveform Scanning

    /// Scans EVERY single sample frame across all channels of the audio file.
    /// If even one sample violates the decibel threshold, the song peak reflects it.
    static func analyzePeakDB(for url: URL) -> Float? {
        guard let audioFile = try? AVAudioFile(forReading: url) else { return nil }
        let format = audioFile.processingFormat
        let frameCapacity = AVAudioFrameCount(16384)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCapacity) else { return nil }

        var maxPeak: Float = 0.0
        while true {
            do {
                try audioFile.read(into: buffer)
            } catch {
                return nil
            }
            guard buffer.frameLength > 0 else { break }
            guard let floatData = buffer.floatChannelData else { continue }

            let channelCount = Int(format.channelCount)
            let frames = Int(buffer.frameLength)
            for channel in 0..<channelCount {
                let channelData = floatData[channel]
                for frame in 0..<frames {
                    let val = abs(channelData[frame])
                    if val > maxPeak {
                        maxPeak = val
                    }
                }
            }
        }

        guard maxPeak > 0 else { return 0.0 }
        return amplitudeToDecibels(maxPeak)
    }

    // MARK: - Song Analysis & Flagging

    /// Scans a single song, saves its peak dB, and updates flagged status.
    @discardableResult
    func analyzeSong(_ song: Song) -> Float? {
        guard let peak = Self.analyzePeakDB(for: song.fileURL) else { return nil }
        DispatchQueue.main.async {
            self.peakDBBySongID[song.id] = peak
            if self.manualFlags[song.id] ?? (peak >= self.thresholdDB) {
                self.loudSongIDs.insert(song.id)
            } else {
                self.loudSongIDs.remove(song.id)
            }
            self.savePersistedData()
        }
        return peak
    }

    /// Asynchronously scans an array of songs in the background.
    func scanSongs(_ songs: [Song]) async {
        guard !songs.isEmpty else { return }

        let started = await MainActor.run {
            guard !self.isScanning else { return false }
            self.isScanning = true
            self.scanProgress = 0.0
            return true
        }
        guard started else { return }

        let total = Double(songs.count)
        var measured: [(UUID, Float)] = []

        for (index, song) in songs.enumerated() {
            await MainActor.run {
                self.currentScanningTitle = song.title
                self.scanProgress = Double(index) / total
            }

            if let peak = Self.analyzePeakDB(for: song.fileURL) {
                measured.append((song.id, peak))
            }
        }

        await MainActor.run {
            for (id, peak) in measured {
                self.peakDBBySongID[id] = peak
                if self.manualFlags[id] ?? (peak >= self.thresholdDB) {
                    self.loudSongIDs.insert(id)
                } else {
                    self.loudSongIDs.remove(id)
                }
            }
            self.isScanning = false
            self.scanProgress = 1.0
            self.currentScanningTitle = ""
            self.savePersistedData()
            if self.pendingSessionScan {
                self.pendingSessionScan = false
                self.scanCurrentSessionIfNeeded()
            }
        }
    }

    /// Scans session songs in the background if they haven't been metered yet.
    @MainActor
    func scanCurrentSessionIfNeeded() {
        guard isEnabled else { return }
        if isScanning {
            pendingSessionScan = true
            return
        }
        let songs = SessionModel.shared.songs
        let unscanned = songs.filter { self.peakDBBySongID[$0.id] == nil }
        guard !unscanned.isEmpty else { return }
        Task {
            await self.scanSongs(unscanned)
        }
    }

    /// Re-evaluates all cached songs against the current decibel threshold.
    func reevaluateAllCachedSongs() {
        var updated = loudSongIDs
        for (id, peak) in peakDBBySongID {
            if manualFlags[id] ?? (peak >= thresholdDB) {
                updated.insert(id)
            } else {
                updated.remove(id)
            }
        }
        self.loudSongIDs = updated
        savePersistedData()
    }

    // MARK: - Manual Marking

    func markAsLoud(_ songID: UUID) {
        manualFlags[songID] = true
        loudSongIDs.insert(songID)
        savePersistedData()
    }

    func markAsQuiet(_ songID: UUID) {
        manualFlags[songID] = false
        loudSongIDs.remove(songID)
        savePersistedData()
    }

    func toggleLoud(_ songID: UUID) {
        if isLoud(songID) {
            markAsQuiet(songID)
        } else {
            markAsLoud(songID)
        }
    }

    func isLoud(_ songID: UUID) -> Bool {
        loudSongIDs.contains(songID)
    }

    func hasManualFlag(_ songID: UUID) -> Bool {
        manualFlags[songID] != nil
    }

    func flagStatus(for songID: UUID) -> String {
        if let manuallyFlagged = manualFlags[songID] {
            return manuallyFlagged ? "MANUALLY FLAGGED" : "MANUALLY CLEARED"
        }
        if isLoud(songID) { return "FLAGGED" }
        return peakDBBySongID[songID] == nil ? "UNMEASURED" : "BELOW THRESHOLD"
    }

    func useAutomaticFlag(for songID: UUID) {
        manualFlags.removeValue(forKey: songID)
        if let peak = peakDBBySongID[songID], peak >= thresholdDB {
            loudSongIDs.insert(songID)
        } else {
            loudSongIDs.remove(songID)
        }
        savePersistedData()
    }

    func shouldSkip(_ songID: UUID) -> Bool {
        isEnabled && autoSkip && isLoud(songID)
    }

    func peakDB(for songID: UUID) -> Float? {
        peakDBBySongID[songID]
    }

    // MARK: - Persistence

    private func savePersistedData() {
        let overrides = Dictionary(uniqueKeysWithValues: manualFlags.map { ($0.key.uuidString, $0.value) })
        UserDefaults.standard.set(overrides, forKey: "volumewarning_manual_flags")
        let idStrings = loudSongIDs.map { $0.uuidString }
        UserDefaults.standard.set(idStrings, forKey: loudSongIDsKey)

        var peakDict: [String: Float] = [:]
        for (id, peak) in peakDBBySongID {
            peakDict[id.uuidString] = peak
        }
        UserDefaults.standard.set(peakDict, forKey: peakCacheKey)
    }

    private func loadPersistedData() {
        if let overrides = UserDefaults.standard.dictionary(forKey: "volumewarning_manual_flags") as? [String: Bool] {
            for (id, isLoud) in overrides {
                if let id = UUID(uuidString: id) { manualFlags[id] = isLoud }
            }
        }
        if let idStrings = UserDefaults.standard.stringArray(forKey: loudSongIDsKey) {
            self.loudSongIDs = Set(idStrings.compactMap { UUID(uuidString: $0) })
        }
        if let peakDict = UserDefaults.standard.dictionary(forKey: peakCacheKey) as? [String: Float] {
            var loaded: [UUID: Float] = [:]
            for (key, val) in peakDict {
                if let id = UUID(uuidString: key) {
                    loaded[id] = val
                }
            }
            self.peakDBBySongID = loaded
        }
    }

    @MainActor
    func clearLoadedData() {
        isEnabled = false
        pendingSessionScan = false
        manualFlags.removeAll()
        peakDBBySongID.removeAll()
        loudSongIDs.removeAll()
        scanProgress = 0
        currentScanningTitle = ""
        autoSkip = true
        autoVolumeLimit = true
        thresholdDB = 85
    }
}

// MARK: - VolumeWarning Side-App View

struct VolumeWarningView: View {
    @Environment(\.deckTheme) private var theme
    @ObservedObject private var service = VolumeWarningService.shared
    @ObservedObject private var session = SessionModel.shared
    @ObservedObject private var library = SongLibrary.shared
    @State private var searchText = ""

    private var allSongs: [Song] {
        var seen = Set<UUID>()
        var list: [Song] = []
        for s in session.songs {
            if seen.insert(s.id).inserted { list.append(s) }
        }
        for s in library.songs {
            if seen.insert(s.id).inserted { list.append(s) }
        }
        if searchText.isEmpty { return list }
        return list.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            ($0.artist?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    headerCard
                    statusAndToggleCard
                    decibelMeterCard
                    optionsCard
                    scanActionCard
                    songsListCard
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 20)
            }
        }
        .navigationTitle("VolumeWarning")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            service.scanCurrentSessionIfNeeded()
        }
    }

    // MARK: - Header Card

    private var headerCard: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(service.isEnabled ? theme.accent : .deckBone.opacity(0.4))
                VStack(alignment: .leading, spacing: 2) {
                    Text("VOLUME WARNING")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(3)
                        .foregroundColor(theme.accent)
                    Text("Side-App · Decibel Meter")
                        .font(.system(.title3, design: .serif))
                        .foregroundColor(.deckBone)
                }
                Spacer()
                Text(service.isEnabled ? "ACTIVE" : "OFF")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(service.isEnabled ? theme.accent.opacity(0.25) : theme.border.opacity(0.3))
                    .foregroundColor(service.isEnabled ? theme.accent : .deckBone.opacity(0.5))
                    .clipShape(Capsule())
            }
            Text("Scans the audio file for sample peaks in dBFS, a digital scale relative to full scale. This meter does not measure sound pressure at your ears.")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.deckBone.opacity(0.65))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.border, lineWidth: 1))
    }

    // MARK: - Status & Master Toggle

    private var statusAndToggleCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(isOn: $service.isEnabled) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Enable VolumeWarning")
                        .font(.system(.body, design: .serif))
                        .foregroundColor(.deckBone)
                    Text("Scans all incoming and library audio tracks.")
                        .font(.caption)
                        .foregroundColor(.deckBone.opacity(0.6))
                }
            }
            .tint(theme.accent)
        }
        .padding(16)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.border, lineWidth: 1))
    }

    // MARK: - Decibel Meter & Threshold Setting

    private var decibelMeterCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("DECIBEL METER THRESHOLD", systemImage: "waveform.badge.exclamationmark")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(2)
                    .foregroundColor(theme.accent)
                Spacer()
                Text("\(VolumeWarningService.digitalPeakLabel(service.thresholdDB))")
                    .font(.system(.title2, design: .monospaced))
                    .bold()
                    .foregroundColor(thresholdColor(service.thresholdDB))
            }

            // Meter Scale Visualization
            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        // Background gradient track
                        LinearGradient(
                            stops: [
                                .init(color: .green.opacity(0.8), location: 0.0),
                                .init(color: .yellow.opacity(0.8), location: 0.5),
                                .init(color: .orange.opacity(0.8), location: 0.75),
                                .init(color: .red.opacity(0.9), location: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(height: 12)
                        .clipShape(Capsule())

                        // Threshold Indicator Needle
                        let ratio = CGFloat(max(0, min(1, (service.thresholdDB - 10) / 130)))
                        Rectangle()
                            .fill(Color.white)
                            .frame(width: 4, height: 20)
                            .cornerRadius(2)
                            .shadow(color: .black.opacity(0.5), radius: 2)
                            .offset(x: max(0, min(geo.size.width - 4, geo.size.width * ratio - 2)))
                    }
                }
                .frame(height: 20)

                HStack {
                    Text("−90 dBFS").font(.system(size: 9, design: .monospaced)).foregroundColor(.green.opacity(0.8))
                    Spacer()
                    Text("−30 dBFS").font(.system(size: 9, design: .monospaced)).foregroundColor(.yellow.opacity(0.8))
                    Spacer()
                    Text("−15 dBFS").font(.system(size: 9, design: .monospaced)).foregroundColor(.orange.opacity(0.8))
                    Spacer()
                    Text("+40 dBFS").font(.system(size: 9, design: .monospaced)).foregroundColor(.red.opacity(0.8))
                }
            }

            Slider(value: $service.thresholdDB, in: 10...140, step: 1)
                .tint(thresholdColor(service.thresholdDB))

            Text("Any track whose waveform peaks at or above \(VolumeWarningService.digitalPeakLabel(service.thresholdDB)) in any decoded sample is automatically flagged.")
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.deckBone.opacity(0.55))
        }
        .padding(16)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.border, lineWidth: 1))
    }

    private func thresholdColor(_ db: Float) -> Color {
        if db < 70 { return .green }
        if db < 85 { return .yellow }
        if db < 100 { return .orange }
        return .red
    }

    // MARK: - Options Card

    private var optionsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("PLAYBACK OPTIONS")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(2)
                .foregroundColor(theme.accent)

            Toggle(isOn: $service.autoSkip) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Automatically skip loud songs")
                        .font(.system(.body, design: .serif))
                        .foregroundColor(.deckBone)
                    Text("Bypasses flagged tracks completely during playback.")
                        .font(.caption)
                        .foregroundColor(.deckBone.opacity(0.6))
                }
            }
            .tint(theme.accent)

            Divider().overlay(theme.border)

            Toggle(isOn: $service.autoVolumeLimit) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Reduce playback gain (25%)")
                        .font(.system(.body, design: .serif))
                        .foregroundColor(.deckBone)
                    Text("Reduces volume to 25% if you confirm playing a flagged song.")
                        .font(.caption)
                        .foregroundColor(.deckBone.opacity(0.6))
                }
            }
            .tint(theme.accent)
        }
        .padding(16)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.border, lineWidth: 1))
    }

    // MARK: - Scan Action Card

    private var scanActionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("METERING STATUS")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(2)
                        .foregroundColor(theme.accent)
                    Text("\(service.peakDBBySongID.count) of \(allSongs.count) tracks metered \u{00B7} \(service.loudSongIDs.count) flagged")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.deckBone.opacity(0.7))
                }
                Spacer()
                Button {
                    Task {
                        await service.scanSongs(allSongs)
                    }
                } label: {
                    if service.isScanning {
                        ProgressView().tint(theme.background)
                    } else {
                        Label("RESCAN", systemImage: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                    }
                }
                .buttonStyle(DeckButtonStyle(accent: true))
                .disabled(service.isScanning || allSongs.isEmpty)
            }

            if service.isScanning {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: service.scanProgress)
                        .tint(theme.accent)
                    Text("Metering: \(service.currentScanningTitle)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.deckBone.opacity(0.6))
                        .lineLimit(1)
                }
            }
        }
        .padding(16)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.border, lineWidth: 1))
    }

    // MARK: - Songs Breakdown List

    private var songsListCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("TRACKS & PEAK DECIBELS")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(2)
                    .foregroundColor(theme.accent)
                Spacer()
                Text("\(allSongs.count) TAPES")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.deckBone.opacity(0.5))
            }

            if allSongs.isEmpty {
                Text("No songs in your library or session to meter.")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.deckBone.opacity(0.4))
                    .padding(.vertical, 8)
            } else {
                ForEach(allSongs) { song in
                    songMeterRow(song)
                }
            }
        }
        .padding(16)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.border, lineWidth: 1))
    }

    private func songMeterRow(_ song: Song) -> some View {
        let isFlagged = service.isLoud(song.id)
        let peak = service.peakDB(for: song.id)
        let hasStatus = peak != nil || service.hasManualFlag(song.id)

        return HStack(spacing: 12) {
            ArtworkView(url: song.artworkURL, size: 36)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 2) {
                Text(song.title)
                    .font(.system(.subheadline, design: .serif))
                    .foregroundColor(.deckBone)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if let p = peak {
                        Text(VolumeWarningService.digitalPeakLabel(p))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(p >= service.thresholdDB ? .red : .green)
                    } else {
                        Text("Unmetered")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.deckBone.opacity(0.4))
                    }
                    if let artist = song.artist, !artist.isEmpty {
                        Text("\u{00B7} \(artist)")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.deckBone.opacity(0.5))
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            // Flag badge & toggle button
            Button {
                service.toggleLoud(song.id)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isFlagged ? "exclamationmark.triangle.fill" : hasStatus ? "checkmark.circle" : "waveform")
                    Text(service.flagStatus(for: song.id))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(isFlagged ? Color.red.opacity(0.2) : theme.border.opacity(0.4))
                .foregroundColor(isFlagged ? .red : hasStatus ? .green.opacity(0.8) : .deckBone.opacity(0.65))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 6)
        .overlay(Divider().overlay(theme.border), alignment: .bottom)
    }
}

// MARK: - Current Song Loudness Sheet (Accessible from PlayerView)

struct SongLoudnessSheet: View {
    @Environment(\.deckTheme) private var theme
    let song: Song
    @ObservedObject private var service = VolumeWarningService.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()
                VStack(spacing: 24) {
                    ArtworkView(url: song.artworkURL, size: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .black.opacity(0.4), radius: 12)

                    VStack(spacing: 4) {
                        Text(song.title)
                            .font(.system(.title3, design: .serif))
                            .foregroundColor(.deckBone)
                            .multilineTextAlignment(.center)
                        if let artist = song.artist {
                            Text(artist)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.deckBone.opacity(0.6))
                        }
                    }

                    // Peak details
                    VStack(spacing: 12) {
                        HStack {
                            Text("Measured Digital Peak:")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.deckBone.opacity(0.7))
                            Spacer()
                            if let peak = service.peakDB(for: song.id) {
                                Text(VolumeWarningService.digitalPeakLabel(peak))
                                    .font(.system(.title2, design: .monospaced))
                                    .bold()
                                    .foregroundColor(peak >= service.thresholdDB ? .red : .green)
                            } else {
                                Text("Pending")
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundColor(.deckBone.opacity(0.4))
                            }
                        }

                        HStack {
                            Text("Threshold Setting:")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.deckBone.opacity(0.7))
                            Spacer()
                            Text("\(VolumeWarningService.digitalPeakLabel(service.thresholdDB))")
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(theme.accent)
                        }

                        Divider().overlay(theme.border)

                        HStack {
                            Text("Status:")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.deckBone.opacity(0.7))
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: service.isLoud(song.id) ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                                Text(service.flagStatus(for: song.id))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                            }
                            .foregroundColor(service.isLoud(song.id) ? .red : .green)
                        }
                    }
                    .padding(16)
                    .background(theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    Button {
                        service.toggleLoud(song.id)
                    } label: {
                        Label(
                            service.isLoud(song.id) ? "REMOVE LOUD FLAG" : "FLAG AS LOUD MANUALLY",
                            systemImage: service.isLoud(song.id) ? "checkmark" : "exclamationmark.triangle"
                        )
                    }
                    .buttonStyle(DeckButtonStyle(accent: true))

                    if service.hasManualFlag(song.id) {
                        Button {
                            service.useAutomaticFlag(for: song.id)
                        } label: {
                            Label("USE AUTOMATIC FLAG", systemImage: "waveform")
                        }
                        .buttonStyle(DeckButtonStyle())
                    }

                    Spacer()
                }
                .padding(24)
            }
            .navigationTitle("Decibel Meter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("DONE") { dismiss() }
                        .foregroundColor(theme.accent)
                }
            }
        }
    }
}
#endif
