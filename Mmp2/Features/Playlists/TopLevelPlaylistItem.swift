//
//  TopLevelPlaylistItem.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/30/26.
//

import Foundation

enum TopLevelPlaylistItem: Identifiable, Hashable {
    case group(TopLevelPlaylistGroup)
    case playlist(TopLevelPlaylist)

    var id: some Hashable {
        switch self {
        case .group(let g): return "group=\(g.id)"
        case .playlist(let p): return "playlist=\(p.id)"
        }
    }
}

extension TopLevelPlaylistItem {
    var sortLevel1: String {
        switch self {
        case .group(let g): return g.playlistGroup.name_normalized
        case .playlist(let p): return p.playlist.name_normalized
        }
    }
    
    var sortLevel2: String {
        switch self {
        case .group(let g): return g.playlistGroup.primitiveName
        case .playlist(let p): return p.playlist.primitiveName
        }
    }
}
