//
//  PlayableItem+Models.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/31/26.
//

import Foundation
import SwiftData
import os

extension PlayableItem {
    /// Caller supplies an already-resolved URL, so it owns the security-scoped access.
    init(source: Source, url: URL, playback: Playback? = nil) {
        self.init(
            reference: .source(source),
            url: url,
            title: source.name, //Self.title(source.mediaCollection.primitiveName, source.primitiveName),
            start: nil,
            end: nil,
            bpm: source.bpm,
            playback: playback ?? source.playback)
    }

    init?(clip: Clip, url: URL, playback: Playback? = nil) {
        let start: Double?
        let end: Double?
        
        do {
            let (startSeconds, endSeconds) = try PlayableItem.guardedConvertMeasuresToTimes(startMeasure: clip.firstMeasure, endMeasure: clip.lastMeasure, measure1Start: clip.source.measure1Start, bpm: clip.bpm)
            start = startSeconds
            end = endSeconds
        } catch {
            Log.playback.error("Failed to calculate start/end clip times: \(error.localizedDescription)")
            start = nil
            end = nil
        }
        self.init(
            reference: .clip(clip),
            url: url,
            title: clip.name, //Self.title(clip.source.mediaCollection.primitiveName, clip.source.primitiveName, clip.primitiveName),
            start: start,
            end: end,
            bpm: clip.bpm,
            playback: playback ?? clip.playback)
    }

    private static func title(_ parts: String?...) -> String {
        parts.map { $0 ?? "?" }.joined(separator: " • ")
    }
    
    static func guardedConvertMeasuresToTimes(startMeasure: Int?, endMeasure: Int?, measure1Start: Double?, bpm: Int?) throws -> (start: Double, end: Double) {
        guard let startMeasure else { throw AppError.invalidStartMeasure }
        guard let endMeasure else { throw AppError.invalidEndMeasure }
        guard let measure1Start else { throw AppError.invalidMeasure1Start }
        guard let bpm else { throw AppError.invalidBPM }
        guard bpm > 0 else { throw AppError.invalidBPM }
        return try PlayableItem.convertMeasuresToTimes(startMeasure: startMeasure, endMeasure: endMeasure, bpm: bpm, measure1Start: measure1Start)
    }
    
    static func convertMeasuresToTimes(startMeasure: Int, endMeasure: Int, bpm: Int, measure1Start: Double) throws -> (start: Double, end: Double) {
        guard bpm > 0 else {
            throw AppError.invalidBPM
        }
        
        let secondsPerBeat = 60.0 / Double(bpm)
        let secondsPerMeasure = secondsPerBeat * 4
        
        let startOffset = startMeasure < 0 ? 0 : 1
        
        let start = measure1Start + (Double(startMeasure - startOffset) * secondsPerMeasure)
        let end = measure1Start + (Double(endMeasure) * secondsPerMeasure)
        
        return (start, end)
    }
}

extension PlaylistItem {
    /// Resolves the media URL, which starts security-scoped access (released by PlaylistController.stop()).
    func makePlayableItem() -> PlayableItem? {
        if let source {
            guard let url = try? source.resolveURL() else { return nil }
            return PlayableItem(source: source, url: url, playback: playback)
        } else if let clip {
            guard let url = try? clip.source.resolveURL() else { return nil }
            return PlayableItem(clip: clip, url: url, playback: playback)
        }
        return nil // TODO: log
    }
}
