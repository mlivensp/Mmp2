import Foundation
import AVFoundation
import SwiftData
import os

@MainActor @Observable
final class MediaPlayerController {
    let player = AVPlayer()
    
    private(set) var playableItem: PlayableItem?
    private var sequencer: StepSequencer?
    
    private var playbackTask: Task<Void, Never>?
    private let playHistoryService: PlayHistoryService

    private var timeObserverToken: Any?
    private let sleepPrevention = SleepPreventionManager()
    
    init(modelContext: ModelContext) {
        playHistoryService = PlayHistoryService(modelContainer: modelContext.container)
    }

    func startObserving(_ player: AVPlayer) {
        let interval = CMTime(seconds: 0.1, preferredTimescale: 600)

        timeObserverToken = player.addPeriodicTimeObserver(
            forInterval: interval,
            queue: .main
        ) { time in
            let position = time.seconds
            Log.playback.notice("Position: \(position)")
        }
    }

    func stopObserving(_ player: AVPlayer) {
        if let token = timeObserverToken {
            player.removeTimeObserver(token)
            timeObserverToken = nil
        }
    }    // MARK: - Loading

    func load(_ playableItem: PlayableItem, forPlaylist: Bool = false) throws {
        stop()
        sequencer = try SequencerFactory.createStepSequencer(
            from: playableItem.playback,
            bpm: playableItem.bpm,
            forPlaylist: forPlaylist
        )
        self.playableItem = playableItem
        player.replaceCurrentItem(with: try makeAVPlayerItem())
    }

    private func makeAVPlayerItem() throws -> AVPlayerItem {
        guard let playableItem else {
            throw AppError.invalidState
        }
        let playerItem = AVPlayerItem(url: playableItem.url)

        if let endAt = playableItem.end {
            playerItem.forwardPlaybackEndTime =
                CMTime(seconds: endAt, preferredTimescale: 600)
        }

        return playerItem
    }
    
    var playRate: Float {
        get { return sequencer?.current ?? 1 }
        set {
            let newSequencer = SequencerFactory.createConstantStepSequencer(value: newValue, bpm: playableItem?.bpm)
            _ = newSequencer.next()
            sequencer = newSequencer
            if newValue != 0 {
                player.defaultRate = newValue
            }
            player.rate = newValue
        }
    }
    
    var displayRate: String {
        return sequencer?.displayRate ?? "?"
    }
    
    var positionSeconds: TimeInterval {
        let currentTime = player.currentTime()
        guard currentTime.isNumeric else { return .zero }
        return currentTime.seconds
    }
    
    var position: String {
        let currentTime = player.currentTime()
        let t = CMTimeGetSeconds(currentTime)
        if !t.isNaN {
            return MediaPlayerController.formatCMTime(currentTime)
        }

        return "0:00"
    }
    
    static func formatCMTime(_ time: CMTime) -> String {
        let seconds = CMTimeGetSeconds(time)
        guard !seconds.isNaN else { return "--:--" }

        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.zeroFormattingBehavior = [.pad]

        return formatter.string(from: seconds) ?? "--:--"
    }

    func start(continuation: @escaping () -> Void) {
        stop()
        sequencer?.reset()
        
        if let playableItem {
                Task {
                    try? await playHistoryService.recordPlay(
                        playableReference: playableItem.reference
                    )
                }
            }
        
        playbackTask = Task {
            Log.playback.notice("Starting playback at \(self.playableItem?.start ?? 0) seconds")
//            timeObserverToken = startObserving(player)
            sleepPrevention.start()
            await playVideoLoop(player, startAt: playableItem?.start)
            Log.playback.notice("Position after playVideoLoop: \(self.position)")
            if !Task.isCancelled { continuation() }
        }
    }
    
    func stop() {
//        stopObserving(player)
        sleepPrevention.stop()
        playbackTask?.cancel()
        playbackTask = nil
        player.pause()
    }
    
    // MARK: - Video
    
    private func playVideoLoop(_ player: AVPlayer, startAt: Double?) async {
        let startTime: CMTime?
        
        if let startAt {
            startTime = CMTime(seconds: startAt, preferredTimescale: 600)
        } else {
            startTime = nil
        }
        
        guard let item = player.currentItem else { return }
        
        // Wait for the item to be ready.
        while item.status == .unknown {
            try? await Task.sleep(for: .milliseconds(50))

            if Task.isCancelled {
                return
            }
        }

        let iterator = NotificationCenter.default
            .notifications(named: .AVPlayerItemDidPlayToEndTime, object: item)
            .makeAsyncIterator()
        
        while !Task.isCancelled {
            guard sequencer?.next() != nil else {
                player.pause()
                return
            }
            
            let _ = await seekPlayer(player, to: startTime ?? .zero)
            if Task.isCancelled { return }
            guard let rate = sequencer?.current else { return }
            if rate != 0 {
                player.defaultRate = rate
            }
            player.rate = rate
            
            // Suspends until the clip end or media end is reached.
            guard await iterator.next() != nil else {
                return
            }
        }
    }
    
    private func seekPlayer(_ player: AVPlayer, to time: CMTime) async -> Bool {
        await withCheckedContinuation { continuation in
            player.seek(
                to: time,
                toleranceBefore: .zero,
                toleranceAfter: .zero
            ) { finished in
                continuation.resume(returning: finished)
            }
        }
    }}
