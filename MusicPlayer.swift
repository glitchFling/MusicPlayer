import AVFoundation
import Combine
import Foundation

final class MusicPlayer: ObservableObject {
    enum PlaybackState: Equatable {
        case idle
        case playing
        case paused
        case finished
    }

    enum PlayerError: LocalizedError, Identifiable {
        case unableToLoad
        case engineUnavailable

        var id: String { errorDescription ?? "player-error" }
        var errorDescription: String? {
            switch self {
            case .unableToLoad: return "This track could not be loaded. Try importing it again."
            case .engineUnavailable: return "Audio is unavailable right now. Try pressing play again."
            }
        }
    }

    @Published private(set) var currentSong: Song?
    @Published private(set) var playbackState: PlaybackState = .idle
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var currentTime: TimeInterval = 0
    @Published var lastError: PlayerError?
    @Published private(set) var volume: Float = 1.0

    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let varispeed = AVAudioUnitVarispeed()
    private let lowSpeedVarispeed = AVAudioUnitVarispeed()
    private let reverb = AVAudioUnitReverb()
    private var audioFile: AVAudioFile?
    private var observers: [NSObjectProtocol] = []
    private var progressTimer: Timer?
    private var progressOffset: TimeInterval = 0
    private var loadGeneration = 0

    init() {
        configureSession()
        setupAudioGraph()
        observers.append(NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            guard let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let interruption = AVAudioSession.InterruptionType(rawValue: type) else { return }
            if interruption == .began { self?.pause() }
        })
        observers.append(NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            guard let rawReason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  AVAudioSession.RouteChangeReason(rawValue: rawReason) == .oldDeviceUnavailable else { return }
            self?.pause()
        })
    }

    deinit {
        progressTimer?.invalidate()
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    private func configureSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.duckOthers])
        } catch { lastError = .engineUnavailable }
    }

    private func setupAudioGraph() {
        audioEngine.attach(playerNode)
        audioEngine.attach(varispeed)
        audioEngine.attach(lowSpeedVarispeed)
        audioEngine.attach(reverb)
        audioEngine.connect(playerNode, to: varispeed, format: nil)
        audioEngine.connect(varispeed, to: lowSpeedVarispeed, format: nil)
        audioEngine.connect(lowSpeedVarispeed, to: reverb, format: nil)
        audioEngine.connect(reverb, to: audioEngine.mainMixerNode, format: nil)
        reverb.loadFactoryPreset(.mediumHall)
        reverb.wetDryMix = 0
    }

    private func startEngineIfNeeded() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setActive(true)
        guard !audioEngine.isRunning else { return }
        do {
            try audioEngine.start()
        } catch {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            throw error
        }
    }

    @discardableResult
    func load(_ song: Song) -> Bool {
#if MUSICPLAYER_ADDONS
        let warning = VolumeWarningService.shared
        guard !warning.shouldSkip(song.id) else { return false }
#endif
        do {
            let file = try AVAudioFile(forReading: song.fileURL)
            do {
                try startEngineIfNeeded()
            } catch {
                lastError = .engineUnavailable
                return false
            }
#if MUSICPLAYER_ADDONS
            Task { @MainActor in
                AspaltVision.shared.analyzeAndLog(song: song)
            }
            if warning.isEnabled {
                if warning.isLoud(song.id) && warning.autoVolumeLimit {
                    setVolume(VolumeWarningService.autoVolumeFactor)
                } else if !warning.isLoud(song.id) {
                    setVolume(1.0)
                }
            }
#endif
            loadGeneration += 1
            let generation = loadGeneration
            stopProgressUpdates()
            playerNode.stop()
            audioFile = file
            currentSong = song
            duration = file.processingFormat.sampleRate > 0
                ? Double(file.length) / file.processingFormat.sampleRate
                : 0
            currentTime = 0
            progressOffset = 0
            playerNode.scheduleFile(file, at: nil, completionCallbackType: .dataPlayedBack) { [weak self] _ in
                DispatchQueue.main.async {
                    guard let self, self.loadGeneration == generation else { return }
                    self.currentTime = self.duration
                    self.stopProgressUpdates()
                    self.playbackState = .finished
                }
            }
            playerNode.play()
            playbackState = .playing
            startProgressUpdates()
            lastError = nil
            return true
        } catch {
            lastError = .unableToLoad
            return false
        }
    }

    func play() {
        if playbackState == .finished, let currentSong {
            load(currentSong)
            return
        }
        guard audioFile != nil else { lastError = .unableToLoad; return }
        do {
            try startEngineIfNeeded()
            playerNode.play()
            playbackState = .playing
            startProgressUpdates()
        } catch { lastError = .engineUnavailable }
    }

    func pause() {
        playerNode.pause()
        stopProgressUpdates()
        if playbackState == .playing { playbackState = .paused }
    }

    func unload() {
        loadGeneration += 1
        playerNode.stop()
        if audioEngine.isRunning {
            audioEngine.pause()
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        stopProgressUpdates()
        audioFile = nil
        currentSong = nil
        duration = 0
        currentTime = 0
        progressOffset = 0
        playbackState = .idle
    }

    func seek(to time: TimeInterval) {
        guard let file = audioFile, duration > 0, time.isFinite else { return }
        let target = min(max(time, 0), duration)
        let wasPlaying = playbackState == .playing
        let sampleRate = file.processingFormat.sampleRate
        loadGeneration += 1
        let generation = loadGeneration
        playerNode.stop()

        let startFrame = AVAudioFramePosition(target * sampleRate)
        let remainingFrames = max(0, file.length - startFrame)
        guard remainingFrames > 0 else {
            progressOffset = duration
            currentTime = duration
            stopProgressUpdates()
            playbackState = .finished
            return
        }

        progressOffset = target
        playerNode.scheduleSegment(
            file,
            startingFrame: startFrame,
            frameCount: AVAudioFrameCount(min(remainingFrames, AVAudioFramePosition(AVAudioFrameCount.max))),
            at: nil,
            completionCallbackType: .dataPlayedBack
        ) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self, self.loadGeneration == generation else { return }
                self.currentTime = self.duration
                self.stopProgressUpdates()
                self.playbackState = .finished
            }
        }
        currentTime = target
        if wasPlaying {
            playerNode.play()
            startProgressUpdates()
        } else {
            playbackState = .paused
        }
    }

    private func startProgressUpdates() {
        guard progressTimer == nil else { return }
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.updateProgress()
        }
    }

    private func stopProgressUpdates() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func updateProgress() {
        guard playbackState == .playing,
              let nodeTime = playerNode.lastRenderTime,
              let playerTime = playerNode.playerTime(forNodeTime: nodeTime),
              playerTime.sampleRate > 0 else { return }
        let time = progressOffset + Double(playerTime.sampleTime) / playerTime.sampleRate
        currentTime = min(max(time, 0), duration)
    }

    func setSpeed(_ speed: Float) {
        let rate = min(max(speed, 0.10), 2.0)
        // Each unit bottoms out at 0.25×. Their rates multiply in series.
        let primaryRate = max(rate, 0.25)
        varispeed.rate = primaryRate
        lowSpeedVarispeed.rate = rate / primaryRate
    }
    func setReverb(amount: Float) { reverb.wetDryMix = min(max(amount, 0), 100) }
    func setVolume(_ newVolume: Float) {
        let clamped = min(max(newVolume, 0), 1.0)
        volume = clamped
        audioEngine.mainMixerNode.outputVolume = clamped
    }
}
