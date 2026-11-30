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

    static func load() throws -> (records: [PlaylistRecord], unreadableCount: Int) {
        let folder = try directory()
        let manager = FileManager.default
        guard manager.fileExists(atPath: folder.path) else { return ([], 0) }
        let files = try manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
            .filter { $0.pathExtension.lowercased() == "plx" }
        let records = files
            .compactMap { url -> PlaylistRecord? in
                guard let data = try? Data(contentsOf: url),
                      let record = try? PropertyListDecoder().decode(PlaylistRecord.self, from: data),
                      record.version == 1 else { return nil }
                return record
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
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
}

private enum PlaylistError: LocalizedError {
    case invalidName
    case duplicateName
    case invalidImage
    case cameraUnavailable
    case cameraAccessDenied

    var errorDescription: String? {
        switch self {
        case .invalidName: "Enter a shorter playlist name with at least one letter, number, or other visible character."
        case .duplicateName: "A playlist with this filename already exists. Choose a different name."
        case .invalidImage: "That image couldn’t be opened. Choose another photo or image file."
        case .cameraUnavailable: "The camera is unavailable. You can choose a photo, file, or symbol instead."
        case .cameraAccessDenied: "Camera access is off for MusicPlayer. You can enable it in Settings or choose a different icon source."
        }
    }
}

struct PlaylistsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var playlists: [PlaylistRecord] = []
    @State private var unreadableCount = 0
    @State private var showingCreate = false
    @State private var showingError = false
    @State private var errorMessage = ""

    var body: some View {
        List {
            if unreadableCount > 0 {
                Label("\(unreadableCount) playlist files couldn’t be read.", systemImage: "exclamationmark.triangle")
                    .font(.subheadline)
                    .foregroundStyle(Color.deckBrass)
                    .listRowBackground(Color.deckGraphite)
            }
            ForEach(playlists) { playlist in
                HStack(spacing: 12) {
                    PlaylistIconView(icon: playlist.icon)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(playlist.name).font(.headline)
                        if let description = playlist.description {
                            Text(description).font(.subheadline).foregroundStyle(Color.deckBone.opacity(0.65))
                        }
                    }
                }
                .listRowBackground(Color.deckGraphite)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.deckCharcoal.ignoresSafeArea())
        .foregroundStyle(Color.deckBone)
        .overlay {
            if playlists.isEmpty && unreadableCount == 0 {
                ContentUnavailableView("No Playlists", systemImage: "music.note.list", description: Text("Tap + to create a playlist."))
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
                        .foregroundStyle(Color.deckBrass)
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay { Circle().strokeBorder(Color.deckBrass.opacity(0.42), lineWidth: 1) }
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
private struct CreatePlaylistView: View {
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
                }
                Section("Icon") {
                    PlaylistIconView(icon: icon)
                    Button { showingFiles = true } label: {
                        Label("Choose from Files", systemImage: "folder")
                    }
                    .disabled(photoItem != nil)
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Choose from Photos", systemImage: "photo")
                    }
                    if photoItem != nil {
                        ProgressView("Loading photo…")
                    }
                    Button {
                        Task { await openCamera() }
                    } label: {
                        Label("Take a Picture", systemImage: "camera")
                    }
                    .disabled(photoItem != nil)
                    NavigationLink {
                        symbolPicker
                    } label: {
                        Label("Choose an SF Symbol", systemImage: "square.grid.2x2")
                    }
                    .disabled(photoItem != nil)
                }
                Section("Description (Optional)") {
                    TextField("Description", text: $details, axis: .vertical)
                        .lineLimit(2...6)
                }
            }
            .tint(.deckBrass)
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
        }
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
    let icon: PlaylistIcon

    var body: some View {
        Group {
            switch icon {
            case .symbol(let name):
                Image(systemName: name).font(.system(size: 20, weight: .medium))
            case .image(let data):
                if let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(systemName: "music.note.list")
                }
            }
        }
        .foregroundStyle(Color.deckBrass)
        .frame(width: 48, height: 48)
        .background(Color.deckCharcoal)
        .clipShape(RoundedRectangle(cornerRadius: 11))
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
