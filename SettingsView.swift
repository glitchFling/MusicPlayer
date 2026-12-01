import SwiftUI

struct SettingsView: View {
    let clearAllData: () throws -> Void
    @Environment(\.deckTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var showingUpdates = false
    @State private var confirmingReset = false
    @State private var resetError: String?
    @AppStorage(DeckTheme.syncPreference) private var syncWithArtwork = false
#if MUSICPLAYER_ADDONS
    @AppStorage("virtuallist_enabled") private var virtualListEnabled = false
    @AppStorage("bettermusic_enabled") private var betterMusicEnabled = false
    @AppStorage("volumewarning_enabled") private var volumeWarningEnabled = false
    @AppStorage("debyltes_enabled") private var deblytesEnabled = false
    @AppStorage("focusonme_enabled") private var focusOnMeEnabled = false
    @ObservedObject private var telemetry = TelemetryAspalt.shared
    @AppStorage("volumewarning_autoskip") private var volumeWarningAutoSkip = true
    @AppStorage("volumewarning_threshold") private var volumeWarningThreshold: Double = 20.0
    @AppStorage("debyltes_speed") private var deblytesSpeed: Double = 10.0
#endif

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            List {
                Section("Theme") {
                    Toggle("Sync With Artwork", isOn: $syncWithArtwork)
                        .foregroundStyle(Color.deckBone)
                        .tint(theme.accent)
                        .listRowBackground(theme.surface)
                        .accessibilityIdentifier("sync-with-artwork")
                }
                Section {
                    Button { showingUpdates = true } label: {
                        HStack {
                            Label("Updates", systemImage: "arrow.down.circle")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.deckBone.opacity(0.45))
                        }
                    }
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)

                    NavigationLink {
                        BackupView()
                    } label: {
                        Label("Backup", systemImage: "externaldrive")
                    }
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)
                } header: {
                    Text("SYSTEM")
                }

                Section("Data") {
                    Button("Clear All Data", role: .destructive) { confirmingReset = true }
                        .listRowBackground(theme.surface)
                }

#if MUSICPLAYER_ADDONS
                Section {
                    Toggle(isOn: $virtualListEnabled) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("VirtualList", systemImage: "list.bullet.indent")
                            Text("Enable multiple playlist support with sub-playlists.")
                                .font(.caption)
                                .foregroundColor(.deckBone.opacity(0.6))
                        }
                    }
                    .tint(theme.accent)
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)
                    .onChange(of: virtualListEnabled) { newValue in
                        VirtualListStore.shared.isEnabled = newValue
                    }
                    Toggle(isOn: $betterMusicEnabled) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("BetterMusic", systemImage: "radio")
                            Text("Audio editing: speed/pitch, bass boost, trim, remove vocals.")
                                .font(.caption)
                                .foregroundColor(.deckBone.opacity(0.6))
                        }
                    }
                    .tint(theme.accent)
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)
                    .onChange(of: betterMusicEnabled) { BetterMusicProcessor.shared.isEnabled = $0 }
                    NavigationLink {
                        VolumeWarningView()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    Label("VolumeWarning", systemImage: "exclamationmark.triangle")
                                    if VolumeWarningService.shared.isEnabled {
                                        Text("ACTIVE")
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(theme.accent.opacity(0.3))
                                            .foregroundColor(theme.accent)
                                            .clipShape(Capsule())
                                    }
                                }
                                Text(VolumeWarningService.shared.isEnabled
                                     ? "Decibel meter active \u{00B7} \(VolumeWarningService.shared.loudSongIDs.count) flagged"
                                     : "Loud song detection & decibel meter side-app.")
                                    .font(.caption)
                                    .foregroundColor(.deckBone.opacity(0.6))
                            }
                            Spacer()
                        }
                    }
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)
                    Toggle(isOn: $deblytesEnabled) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("DeBlytes", systemImage: "memorychip")
                            Text("Partial audio caching to save RAM. Slider disabled until fully loaded.")
                                .font(.caption)
                                .foregroundColor(.deckBone.opacity(0.6))
                        }
                    }
                    .tint(theme.accent)
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)
                    .onChange(of: deblytesEnabled) { DeBlytesService.shared.isEnabled = $0 }
                    if deblytesEnabled {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Download speed: \(deblytesSpeed, specifier: "%.0f") MB/s")
                                    .font(.subheadline)
                                    .foregroundColor(.deckBone.opacity(0.8))
                                Spacer()
                            }
                            Slider(value: $deblytesSpeed, in: 1...50, step: 1)
                                .tint(theme.accent)
                                .onChange(of: deblytesSpeed) { DeBlytesService.shared.downloadSpeedMBs = Float($0) }
                        }
                        .listRowBackground(theme.surface)
                    }
                    Toggle(isOn: $focusOnMeEnabled) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("FocusOnMe", systemImage: "eye")
                            Text("Prevents audio backgrounding. May require app restart.")
                                .font(.caption)
                                .foregroundColor(.deckBone.opacity(0.6))
                        }
                    }
                    .tint(theme.accent)
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)
                    .onChange(of: focusOnMeEnabled) { FocusOnMeService.shared.isEnabled = $0 }
                } header: {
                    Text("APPLICATIONS")
                } footer: {
                    Text("All modules are built-in. Enable individually above.")
                        .foregroundColor(.deckBone.opacity(0.6))
                }

                Section {
                    Toggle(isOn: $telemetry.isEnabled) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Telemetry Aspalt", systemImage: "waveform.path.ecg")
                            Text("Local-only session logs (.log files). Vision artwork analysis. Nothing leaves your device.")
                                .font(.caption)
                                .foregroundColor(.deckBone.opacity(0.6))
                        }
                    }
                    .tint(theme.accent)
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)
                    if telemetry.isEnabled {
                        Button(role: .destructive) {
                            telemetry.clearAllLogs()
                        } label: {
                            Label("Delete All Logs", systemImage: "trash")
                        }
                        .foregroundColor(.deckBone)
                        .listRowBackground(theme.surface)
                    }
                } header: {
                    Text("TELEMETRY ASPALT")
                } footer: {
                    Text("Logs are stored on-device in Files → MusicPlayer → Telemetry. No API keys, no network, no upload.")
                        .foregroundColor(.deckBone.opacity(0.6))
                }
#endif
            }
            .scrollContentBackground(.hidden)
            .foregroundColor(.deckBone)
            .tint(theme.accent)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("DONE") { dismiss() }
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(theme.accent)
            }
        }
        .sheet(isPresented: $showingUpdates) {
            NavigationStack { UpdatesView() }
        }
        .alert("Clear all MusicPlayer data?", isPresented: $confirmingReset) {
            Button("Clear All Data", role: .destructive) {
                do { try clearAllData() }
                catch { resetError = error.localizedDescription }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes imported songs, artwork, the session, playlists, favorites, presets, and settings from MusicPlayer. The app will return to a fresh Library.")
        }
        .alert("Couldn’t reset MusicPlayer", isPresented: Binding(
            get: { resetError != nil },
            set: { if !$0 { resetError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(resetError ?? "")
        }
    }
}

struct UpdatesView: View {
    @Environment(\.deckTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var isWorking = false
    @State private var errorMessage: String?
    @State private var download: DownloadedIPA?
    @State private var downloadTask: Task<Void, Never>?

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "\(version) (\(build))"
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            List {
                Section {
                    HStack {
                        Text("Installed version")
                        Spacer()
                        Text(appVersion).foregroundColor(.deckBone.opacity(0.6))
                    }
                    .listRowBackground(theme.surface)
                } header: {
                    Text("THIS DEVICE")
                }

                Section {
                    Button {
                        guard downloadTask == nil else { return }
                        downloadTask = Task { await getLatestIPA() }
                    } label: {
                        HStack {
                            Label("Get Latest IPA", systemImage: "arrow.down.circle.fill")
                            Spacer()
                            if isWorking { ProgressView().tint(theme.accent) }
                        }
                    }
                    .disabled(isWorking)
                    .foregroundColor(.deckBone)
                    .listRowBackground(theme.surface)
                } header: {
                    Text("UPDATES")
                } footer: {
                    Text("Downloads the latest stable GitHub Release and opens the share sheet. It does not install the IPA automatically.")
                        .foregroundColor(.deckBone.opacity(0.6))
                }
            }
            .scrollContentBackground(.hidden)
            .foregroundColor(.deckBone)
            .tint(theme.accent)
        }
        .navigationTitle("Updates")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("DONE") { dismiss() }
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(theme.accent)
            }
        }
        .alert("Update unavailable", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "Try again later.")
        }
        .sheet(item: $download) { item in
            ShareSheet(items: [item.url]) {
                try? FileManager.default.removeItem(at: item.url)
                download = nil
            }
        }
        .onDisappear {
            downloadTask?.cancel()
            if let url = download?.url { try? FileManager.default.removeItem(at: url) }
            download = nil
        }
    }

    private func getLatestIPA() async {
        guard !isWorking else { return }
        isWorking = true
        defer {
            isWorking = false
            downloadTask = nil
        }
        do {
            let item = try await UpdateService.downloadLatestIPA()
            guard !Task.isCancelled else {
                try? FileManager.default.removeItem(at: item.url)
                return
            }
            download = item
        } catch let error as UpdateService.UpdateError {
            if !Task.isCancelled { errorMessage = error.localizedDescription }
        } catch {
            if !Task.isCancelled { errorMessage = UpdateService.UpdateError.downloadFailed.localizedDescription }
        }
    }
}
