//
//  ModelContext+Extensions.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/8/26.
//

import Foundation
import SwiftData

extension ModelContext {
    public func deleteAllData() throws {
        let settings = try fetch(FetchDescriptor<Settings>())
        for setting in settings {
            delete(setting)
        }
        
        let mediaCollections = try fetch(FetchDescriptor<MediaCollection>())
        for mediaCollection in mediaCollections {
            delete(mediaCollection)
        }
        
        let playlistGroups = try fetch(FetchDescriptor<PlaylistGroup>())
        for playlistGroup in playlistGroups {
            delete(playlistGroup)
        }
        
        let playlists = try fetch(FetchDescriptor<Playlist>())
        for playlist in playlists {
            delete(playlist)
        }
//        try delete(model: Settings.self)
//        try delete(model: MediaCollection.self)
//        try delete(model: PlaylistGroup.self)
//        try delete(model: Playlist.self)
    }
}
