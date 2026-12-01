import AVFoundation
import ImageIO
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import UIKit

private struct PlaylistRecord: Codable, Identifiable {
    var version = 1
    var id = UUID()
    let name: String
    let icon: PlaylistIcon
    let description: String?
    var songIDs: [UUID]?
}

private struct SavedPlaylist: Identifiable {
    var record: PlaylistRecord
    let fileURL: URL
    var id: UUID { record.id }
}

private enum PlaylistIcon: Codable {
    case symbol(String)
    case image(Data)
}

private enum PlaylistFiles {
    static func directory() throws -> URL {
        try FileManager.default.url(
            for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        .appendingPathComponent("MusicPlayer", isDirectory: true)
        .appendingPathComponent("Playlists", isDirectory: true)
    }

    static func load() throws -> (records: [SavedPlaylist], unreadableCount: Int) {
        let folder = try directory()
        let manager = FileManager.default
        guard manager.fileExists(atPath: folder.path) else { return ([], 0) }
        let files = try manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
            .filter { $0.pathExtension.lowercased() == "plx" }
        let records = files
            .compactMap { url -> SavedPlaylist? in
                guard let data = try? Data(contentsOf: url),
                      let record = try? PropertyListDecoder().decode(PlaylistRecord.self, from: data),
                      record.version == 1 else { return nil }
                return SavedPlaylist(record: record, fileURL: url)
            }
            .sorted { $0.record.name.localizedStandardCompare($1.record.name) == .orderedAscending }
        return (records, files.count - records.count)
    }

    static func save(_ record: PlaylistRecord) throws {
        let reserved = CharacterSet(charactersIn: "/\\:*?\"<>|").union(.controlCharacters)
        let filename = record.name.components(separatedBy: reserved).joined(separator: "-")
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ".")))
        guard !filename.isEmpty, filename.utf8.count <= 240 else {
            throw PlaylistError.invalidName
        }

        let folder = try directory()
        let manager = FileManager.default
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        let destination = folder.appendingPathComponent(filename).appendingPathExtension("plx")
        if try manager.contentsOfDirectory(atPath: folder.path).contains(where: {
            $0.compare(destination.lastPathComponent, options: [.caseInsensitive]) == .orderedSame
        }) {
            throw PlaylistError.duplicateName
        }
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let staging = folder.appendingPathComponent(UUID().uuidString).appendingPathExtension("tmp")
        defer { try? manager.removeItem(at: staging) }
        try encoder.encode(record).write(to: staging, options: .atomic)
        try manager.moveItem(at: staging, to: destination)
    }

    static func updateSongs(_ songIDs: [UUID], in playlist: SavedPlaylist) throws -> SavedPlaylist {
        let data = try Data(contentsOf: playlist.fileURL)
        let current = try PropertyListDecoder().decode(PlaylistRecord.self, from: data)
        guard current.id == playlist.id, current.version == 1,
              current.songIDs == playlist.record.songIDs else {
            throw PlaylistError.changedOnDisk
        }
        var updated = SavedPlaylist(record: current, fileURL: playlist.fileURL)
        updated.record.songIDs = songIDs
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(updated.record).write(to: updated.fileURL, options: .atomic)
        return updated
    }
}

private enum PlaylistError: LocalizedError {
    case invalidName
    case duplicateName
    case invalidImage
    case cameraUnavailable
    case cameraAccessDenied
    case changedOnDisk

    var errorDescription: String? {
        switch self {
        case .invalidName: "Enter a shorter playlist name with at least one letter, number, or other visible character."
        case .duplicateName: "A playlist with this filename already exists. Choose a different name."
        case .invalidImage: "That image couldn’t be opened. Choose another photo or image file."
        case .cameraUnavailable: "The camera is unavailable. You can choose a photo, file, or symbol instead."
        case .cameraAccessDenied: "Camera access is off for MusicPlayer. You can enable it in Settings or choose a different icon source."
        case .changedOnDisk: "The playlist changed on disk. Go back and reopen it before editing."
        }
    }
}

struct PlaylistsView: View {
    let play: ([Song], Song) -> Void

    @Environment(\.deckTheme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @State private var playlists: [SavedPlaylist] = []
    @State private var unreadableCount = 0
    @State private var showingCreate = false
    @State private var showingError = false
    @State private var errorMessage = ""

    var body: some View {
        List {
            if unreadableCount > 0 {
                Label("\(unreadableCount) playlist files couldn’t be read.", systemImage: "exclamationmark.triangle")
                    .font(.subheadline)
                    .foregroundStyle(theme.accent)
                    .listRowBackground(theme.surface)
            }
            ForEach(playlists) { playlist in
                NavigationLink(value: playlist.id) {
                    HStack(spacing: 12) {
                        PlaylistIconView(icon: playlist.record.icon)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(playlist.record.name).font(.headline)
                            if let description = playlist.record.description {
                                Text(description).font(.subheadline).foregroundStyle(Color.deckBone.opacity(0.65))
                            }
                        }
                    }
                }
                .listRowBackground(theme.surface)
            }
        }
        .scrollContentBackground(.hidden)
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(Color.deckBone)
        .overlay {
            if playlists.isEmpty && unreadableCount == 0 {
                ContentUnavailableView("No Playlists", systemImage: "music.note.list", description: Text("Tap + to create a playlist."))
            }
        }
        .navigationDestination(for: UUID.self) { id in
            if let playlist = playlists.first(where: { $0.id == id }) {
                PlaylistDetailView(playlist: playlist, play: play, onUpdate: reload)
            }
        }
        .navigationTitle("Playlists")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingCreate = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(theme.accent)
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay { Circle().strokeBorder(theme.accent.opacity(0.42), lineWidth: 1) }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Create playlist")
            }
        }
        .sheet(isPresented: $showingCreate, onDismiss: reload) {
            CreatePlaylistView()
        }
        .task { reload() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { reload() }
        }
        .alert("Playlists", isPresented: $showingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    private func reload() {
        do {
            let loaded = try PlaylistFiles.load()
            playlists = loaded.records
            unreadableCount = loaded.unreadableCount
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
        }
    }
}

@MainActor
private struct PlaylistDetailView: View {
    @Environment(\.deckTheme) private var theme
    @ObservedObject private var library = SongLibrary.shared
    @State var playlist: SavedPlaylist
    let play: ([Song], Song) -> Void
    let onUpdate: () -> Void
    @State private var showingPicker = false
    @State private var error: String?

    private var songIDs: [UUID] { playlist.record.songIDs ?? [] }
    private var songsByID: [UUID: Song] {
        Dictionary(library.songs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        let lookup = songsByID
        let tracks = songIDs.compactMap { lookup[$0] }
        List {
            playlistHeader(tracks: tracks)
                .listRowInsets(EdgeInsets(top: 20, leading: 24, bottom: 28, trailing: 24))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            if songIDs.isEmpty {
                Text("No songs yet. Tap + to add music from your library.")
                    .font(.subheadline)
                    .foregroundStyle(Color.deckBone.opacity(0.68))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            ForEach(Array(songIDs.enumerated()), id: \.element) { index, id in
                trackRow(number: index + 1, id: id, song: lookup[id], tracks: tracks)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(Color.deckBone)
        .tint(theme.accent)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPicker) { songPicker }
        .alert("Couldn’t update playlist", isPresented: Binding(
            get: { error != nil },
            set: { if !$0 { error = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(error ?? "")
        }
    }

    private func playlistHeader(tracks: [Song]) -> some View {
        VStack(spacing: 16) {
            PlaylistIconView(icon: playlist.record.icon, size: 236)
                .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(theme.border, lineWidth: 1) }
                .shadow(color: theme.accent.opacity(0.24), radius: 22, y: 8)
                .padding(.bottom, 8)

            VStack(spacing: 5) {
                Text(playlist.record.name)
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                if let description = playlist.record.description {
                    Text(description).font(.subheadline)
                }
                Text(songIDs.count == 1 ? "1 track" : "\(songIDs.count) tracks")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(theme.accent)
            }
            .multilineTextAlignment(.center)

            HStack(spacing: 10) {
                Button {
                    let shuffled = tracks.shuffled()
                    if let first = shuffled.first { play(shuffled, first) }
                } label: {
                    Image(systemName: "shuffle")
                }
                .buttonStyle(DeckIconButtonStyle())
                .accessibilityLabel("Shuffle playlist")
                .disabled(tracks.count < 2)
                .opacity(tracks.count < 2 ? 0.42 : 1)

                Button {
                    if let first = tracks.first { play(tracks, first) }
                } label: {
                    Label("Play Playlist", systemImage: "play.fill")
                }
                .buttonStyle(DeckButtonStyle(accent: true))
                .disabled(tracks.isEmpty)
                .opacity(tracks.isEmpty ? 0.42 : 1)

                Button {
                    showingPicker = true
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(DeckIconButtonStyle())
                .accessibilityLabel("Add Songs")
            }
            .frame(maxWidth: 420)
        }
        .frame(maxWidth: .infinity)
    }

    private func trackRow(number: Int, id: UUID, song: Song?, tracks: [Song]) -> some View {
        HStack(spacing: 12) {
            Text("\(number)")
                .font(.system(.caption, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(theme.accent)
                .frame(minWidth: 18, alignment: .trailing)
                .accessibilityHidden(true)
            Button {
                if let song { play(tracks, song) }
            } label: {
                songLabel(song)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(song == nil)

            Menu {
                Button(role: .destructive) {
                    removeSong(id)
                } label: {
                    Label("Remove from Playlist", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(theme.accent)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Options for \(song?.title ?? "unavailable song")")
        }
        .listRowBackground(Color.clear)
        .listRowSeparatorTint(theme.border)
        .swipeActions(allowsFullSwipe: false) {
            Button("Remove", role: .destructive) { removeSong(id) }
        }
    }

    private func songLabel(_ song: Song?) -> some View {
        HStack(spacing: 10) {
            ArtworkView(url: song?.artworkURL, size: 42)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(song?.title ?? "Song unavailable")
                if let artist = song?.artist, !artist.isEmpty {
                    Text(artist)
                        .font(.caption)
                        .foregroundStyle(Color.deckBone.opacity(0.64))
                }
            }
        }
    }

    private func removeSong(_ id: UUID) {
        save(songIDs.filter { $0 != id })
    }

    private var songPicker: some View {
        let saved = Set(songIDs)
        let available = library.songs.filter { !saved.contains($0.id) }
        return NavigationStack {
            List(available) { song in
                Button {
                    save(songIDs + [song.id])
                } label: {
                    HStack {
                        songLabel(song)
                        Spacer()
                        Image(systemName: "plus.circle").foregroundStyle(theme.accent)
                    }
                }
                .accessibilityIdentifier("playlist-picker-song-\(song.id.uuidString)")
                .listRowBackground(theme.surface)
            }
            .overlay {
                if available.isEmpty {
                    ContentUnavailableView("No Songs to Add", systemImage: "music.note",
                                           description: Text("Import more music from the main screen."))
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .foregroundStyle(Color.deckBone)
            .tint(theme.accent)
            .navigationTitle("Add Songs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { showingPicker = false }
                }
            }
        }
    }

    private func save(_ ids: [UUID]) {
        do {
            playlist = try PlaylistFiles.updateSongs(ids, in: playlist)
            onUpdate()
        } catch {
            showingPicker = false
            self.error = error.localizedDescription
            onUpdate()
        }
    }
}

@MainActor
private struct CreatePlaylistView: View {
    @Environment(\.deckTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var details = ""
    @State private var icon = PlaylistIcon.symbol("music.note.list")
    @State private var photoItem: PhotosPickerItem?
    @State private var showingFiles = false
    @State private var showingCamera = false
    @State private var showingError = false
    @State private var errorMessage = ""

    private let symbols: [(name: String, label: String)] = [
        ("music.note.list", "Music list"), ("music.note", "Music note"),
        ("headphones", "Headphones"), ("waveform", "Sound wave"),
        ("heart.fill", "Heart"), ("star.fill", "Star"),
        ("moon.stars", "Moon and stars"), ("sun.max", "Sun"),
        ("bolt.fill", "Lightning"), ("flame.fill", "Flame"),
        ("cloud.rain", "Rain cloud"), ("sparkles", "Sparkles")
    ]

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Playlist name", text: $name)
                        .listRowBackground(theme.surface)
                }
                Section("Icon") {
                    PlaylistIconView(icon: icon)
                        .listRowBackground(theme.surface)
                    Button { showingFiles = true } label: {
                        Label("Choose from Files", systemImage: "folder")
                    }
                    .disabled(photoItem != nil)
                    .listRowBackground(theme.surface)
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Choose from Photos", systemImage: "photo")
                    }
                    .listRowBackground(theme.surface)
                    if photoItem != nil {
                        ProgressView("Loading photo…")
                            .listRowBackground(theme.surface)
                    }
                    Button {
                        Task { await openCamera() }
                    } label: {
                        Label("Take a Picture", systemImage: "camera")
                    }
                    .disabled(photoItem != nil)
                    .listRowBackground(theme.surface)
                    NavigationLink {
                        symbolPicker
                    } label: {
                        Label("Choose an SF Symbol", systemImage: "square.grid.2x2")
                    }
                    .disabled(photoItem != nil)
                    .listRowBackground(theme.surface)
                }
                Section("Description (Optional)") {
                    TextField("Description", text: $details, axis: .vertical)
                        .lineLimit(2...6)
                        .listRowBackground(theme.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .foregroundStyle(Color.deckBone)
            .tint(theme.accent)
            .navigationTitle("Create Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: save)
                        .disabled(trimmedName.isEmpty || photoItem != nil)
                }
            }
            .fileImporter(isPresented: $showingFiles, allowedContentTypes: [.image]) { result in
                do {
                    let url = try result.get()
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    try useImage(CGImageSourceCreateWithURL(url as CFURL, nil))
                } catch {
                    report(error)
                }
            }
            .task(id: photoItem) { await loadPhoto() }
            .fullScreenCover(isPresented: $showingCamera) {
                PlaylistCamera { image in
                    showingCamera = false
                    guard let image else { return }
                    do {
                        icon = .image(try PlaylistImages.encode(image))
                    } catch {
                        report(error)
                    }
                }
                .ignoresSafeArea()
            }
            .alert("Create Playlist", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private var symbolPicker: some View {
        List(symbols.indices, id: \.self) { index in
            let symbol = symbols[index]
            Button {
                icon = .symbol(symbol.name)
            } label: {
                HStack {
                    Label(symbol.label, systemImage: symbol.name)
                    Spacer()
                    if case .symbol(let selected) = icon, selected == symbol.name {
                        Image(systemName: "checkmark")
                            .accessibilityLabel("Selected")
                    }
                }
            }
            .listRowBackground(theme.surface)
        }
        .scrollContentBackground(.hidden)
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(Color.deckBone)
        .navigationTitle("SF Symbols")
        .navigationBarTitleDisplayMode(.inline)
    }

    @MainActor
    private func openCamera() async {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            report(PlaylistError.cameraUnavailable)
            return
        }
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            report(PlaylistError.cameraAccessDenied)
            return
        }
        showingCamera = true
    }

    private func loadPhoto() async {
        guard let item = photoItem else { return }
        do {
            let data = try await item.loadTransferable(type: Data.self)
            guard !Task.isCancelled, photoItem == item else { return }
            guard let data else { throw PlaylistError.invalidImage }
            try useImage(CGImageSourceCreateWithData(data as CFData, nil))
            photoItem = nil
        } catch {
            guard !Task.isCancelled, photoItem == item else { return }
            photoItem = nil
            report(error)
        }
    }

    private func useImage(_ source: CGImageSource?) throws {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 512
        ]
        guard let source,
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw PlaylistError.invalidImage
        }
        icon = .image(try PlaylistImages.encode(UIImage(cgImage: thumbnail)))
    }

    private func save() {
        let description = details.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try PlaylistFiles.save(PlaylistRecord(
                name: trimmedName, icon: icon, description: description.isEmpty ? nil : description
            ))
            dismiss()
        } catch {
            report(error)
        }
    }

    private func report(_ error: Error) {
        errorMessage = error.localizedDescription
        showingError = true
    }
}

private struct PlaylistIconView: View {
    @Environment(\.deckTheme) private var theme
    let icon: PlaylistIcon
    var size: CGFloat = 48

    var body: some View {
        Group {
            switch icon {
            case .symbol(let name):
                Image(systemName: name).font(.system(size: size * 0.42, weight: .medium))
            case .image(let data):
                if let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(systemName: "music.note.list").font(.system(size: size * 0.42))
                }
            }
        }
        .foregroundStyle(theme.accent)
        .frame(width: size, height: size)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: size > 48 ? 18 : 11))
        .accessibilityHidden(true)
    }
}

@MainActor
private enum PlaylistImages {
    static func encode(_ image: UIImage) throws -> Data {
        let longestSide = max(image.size.width, image.size.height)
        guard longestSide > 0 else { throw PlaylistError.invalidImage }
        let scale = min(1, 512 / longestSide)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let thumbnail = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let data = thumbnail.jpegData(compressionQuality: 0.86) else { throw PlaylistError.invalidImage }
        return data
    }
}

private struct PlaylistCamera: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onFinish: (UIImage?) -> Void

        init(onFinish: @escaping (UIImage?) -> Void) { self.onFinish = onFinish }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onFinish(nil) }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            onFinish(info[.originalImage] as? UIImage)
        }
    }
}
