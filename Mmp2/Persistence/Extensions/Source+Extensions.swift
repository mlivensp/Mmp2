//
//  Source+Extensions.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/6/26.
//

import Foundation
import SwiftData
import os

extension Source {
    var effectiveSortOrder: Int {
        (sourceGroup == nil ? sortOrder : sourceGroup?.sortOrder) ?? 0
    }
}

extension Source {
    /// Detached draft: not inserted, not linked to a collection.
    static func makeDraft(
        name: String = "",
        sortOrder: Int = 0,
        measure1Start: Double? = nil,
        isFavorite: Bool = false,
        isExpanded: Bool = false,
        bpm: Int? = nil,
        path: String? = nil,
        bookmark: Data? = nil,
        duration: Double = 0,
        pathIsValid: Bool = false,
        isArchived: Bool = false,
        lastPlayed: Date? = nil,
        numberTimesPlayed: Int = 0,
        notes: String? = nil,
        mediaCollection: MediaCollection,
        playback: Playback? = nil,
        sourceGroup: SourceGroup? = nil
    ) -> Source {
        let draftPlayback = playback ?? Playback.makeDraft()
        
        return Source(
            name: name,
            sortOrder: sortOrder,
            measure1Start: measure1Start,
            isFavorite: isFavorite,
            isExpanded: isExpanded,
            bpm: bpm,
            path: path,
            bookmark: bookmark,
            duration: duration,
            pathIsValid: pathIsValid,
            isArchived: isArchived,
            lastPlayed: lastPlayed,
            numberTimesPlayed: numberTimesPlayed,
            notes: notes,
            mediaCollection: mediaCollection,
            playback: draftPlayback,
            sourceGroup: sourceGroup
        )
    }

    public func resolveURL() throws -> URL? {
        guard let bookmark = bookmark else { return nil }
        
        let url: URL
        var isStale = false
        
        do {
            url = try URL(
                resolvingBookmarkData: bookmark,
                options: [.withoutUI, .withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            if isStale {
                let message = "⚠️ Stale bookmark for media"
                Log.media.error("\(message)")
                // TODO: mark path invlid
                // TODO: trigger re-bookmark flow
                return nil
            }
            
            let ok = url.startAccessingSecurityScopedResource()
            print("startAccessingSecurityScopedResource = \(ok) for \(url.path)")
            
            guard ok else {
                let message = "❌ Failed to start security-scoped access for \(url.path)"
                Log.filesystem.warning("\(message)")
                return nil
            }
        } catch {
            let message = "❌ resolveURL error: \(error)"
            Log.filesystem.warning("\(message)")
            return nil
        }
        
        return url
    }
    
    var name: String {
        let parts = [
            self.mediaCollection.primitiveName,
            self.primitiveName
        ]
        
        return parts.joined(separator: nameSeparator)
    }
}
