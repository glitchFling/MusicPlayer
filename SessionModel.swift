import Combine
import Foundation

@MainActor
final class SessionModel: ObservableObject {
    static let shared = SessionModel()

    private static let savedSongIDsKey = "session_song_ids"
    private static let savedSessionKey = "session_order_and_restored_tracks"

    private struct SavedSession: Codable {
        let ids: [UUID]
        let restoredTracks: [Song]
    }

    @Published private var queue: SongSession<Song> {
        didSet { saveSession() }
    }

    var songs: [Song] { queue.songs }

    private init() {
        let defaults = UserDefaults.standard
        let library = SongLibrary.shared.songs
        if let data = defaults.data(forKey: Self.savedSessionKey),
           let saved = try? JSONDecoder().decode(SavedSession.self, from: data) {
            let restoredIDs = Set(saved.restoredTracks.map(\.id))
            let restoredTracks = saved.restoredTracks.filter {
                FileManager.default.fileExists(atPath: $0.fileURL.path)
            }
            let available = restoredTracks + library.filter { !restoredIDs.contains($0.id) }
            queue = SongSession(library: available, savedIDs: saved.ids)
            return
        }
        let savedIDs = defaults.stringArray(forKey: Self.savedSongIDsKey)?
            .compactMap { UUID(uuidString: $0) }
        queue = SongSession(library: library, savedIDs: savedIDs)
    }

    private func saveSession() {
        let libraryURLs = Dictionary(
            SongLibrary.shared.songs.map { ($0.id, $0.fileURL) },
            uniquingKeysWith: { first, _ in first }
        )
        let restoredTracks = queue.songs.filter { libraryURLs[$0.id] != $0.fileURL }
        let saved = SavedSession(ids: queue.ids, restoredTracks: restoredTracks)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        UserDefaults.standard.set(data, forKey: Self.savedSessionKey)
    }

    func contains(_ song: Song) -> Bool {
        queue.contains(song)
    }

    func addToSession(_ song: Song) {
        guard !contains(song) else { return }
        queue.add(song)
    }

    func addToSession(_ songs: [Song]) {
        for song in songs { addToSession(song) }
    }

    func removeFromSession(_ song: Song) {
        queue.remove(song)
    }

    func clear() {
        queue.clear()
    }

    func replaceAll(with songs: [Song]) {
        queue = SongSession(library: songs)
    }

    func randomSong(excluding currentID: UUID?, eligible: (Song) -> Bool) -> Song? {
        queue.randomSong(excluding: currentID, eligible: eligible)
    }
}
