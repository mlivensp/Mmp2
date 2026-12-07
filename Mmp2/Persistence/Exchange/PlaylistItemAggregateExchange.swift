//
//  PlaylistItemBundle.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/2/26.
//

import Foundation

struct PlaylistItemAggregateExchange: Codable {
    let playlistItem: PlaylistItemExchange
    let playback: PlaybackExchange?
}
