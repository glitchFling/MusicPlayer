public struct SongSession<Track: Identifiable> {
    public private(set) var songs: [Track]

    public init(library: [Track], savedIDs: [Track.ID]? = nil) {
        let tracksByID = Dictionary(library.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var seen = Set<Track.ID>()
        let order = savedIDs ?? library.map { $0.id }
        songs = order.filter { seen.insert($0).inserted }.compactMap { tracksByID[$0] }
    }

    public var ids: [Track.ID] { songs.map { $0.id } }

    public func contains(_ song: Track) -> Bool {
        songs.contains { $0.id == song.id }
    }

    public mutating func add(_ song: Track) {
        guard !contains(song) else { return }
        songs.append(song)
    }

    public mutating func remove(_ song: Track) {
        songs.removeAll { $0.id == song.id }
    }

    public mutating func clear() {
        songs.removeAll()
    }

    public func randomSong(excluding currentID: Track.ID?, eligible: (Track) -> Bool) -> Track? {
        let playable = songs.filter(eligible)
        if playable.count <= 1 { return playable.first }
        return playable.filter { $0.id != currentID }.randomElement()
    }
}
