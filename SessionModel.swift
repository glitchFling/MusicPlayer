import Combine
import Foundation

@MainActor
final class SessionModel: ObservableObject {
    static let shared = SessionModel()

    private static let savedSongIDsKey = "session_song_ids"

    @Published private var queue: SongSession<Song> {
        didSet {
            UserDefaults.standard.set(queue.ids.map { $0.uuidString }, forKey: Self.savedSongIDsKey)
        }
    }

    var songs: [Song] { queue.songs }

    private init() {
        let savedIDs = UserDefaults.standard.stringArray(forKey: Self.savedSongIDsKey)?
            .compactMap { UUID(uuidString: $0) }
        queue = SongSession(library: SongLibrary.shared.songs, savedIDs: savedIDs)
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
