//
//  BackgroundPersistence.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/28/26.
//

import Foundation
import SwiftData

@ModelActor
actor BackgroundPersistence {
    struct ClipTimingUpdate: Sendable {
        let clipID: PersistentIdentifier
        let startSeconds: Double
        let endSeconds: Double
    }

    func updateClipStartEndTimes(forSourceID sourceID: PersistentIdentifier) throws -> [ClipTimingUpdate] {
        var fetchDescriptor = FetchDescriptor<Source>(predicate: #Predicate {
            $0.id == sourceID
        })
        
        fetchDescriptor.relationshipKeyPathsForPrefetching = [
                \Source.clips
            ]
        guard let source = try modelContext.fetch(fetchDescriptor).first else { return [] }
        guard let measure1Start = source.measure1Start else { return [] }
        var updates: [ClipTimingUpdate] = []
        for clip in source.clips {
            if let firstMeasure = clip.firstMeasure, let lastMeasure = clip.lastMeasure, let bpm = clip.bpm {
                let (start, end) = try PlayableItem.convertMeasuresToTimes(startMeasure: firstMeasure, endMeasure: lastMeasure, bpm: bpm, measure1Start: measure1Start)
                clip.startSeconds = start
                clip.endSeconds = end
                updates.append(
                    ClipTimingUpdate(
                        clipID: clip.persistentModelID,
                        startSeconds: start,
                        endSeconds: end
                    )
                )
            }
        }
        try modelContext.save()
        return updates
    }
}
