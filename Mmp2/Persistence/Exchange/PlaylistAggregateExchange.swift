//
//  PlaylistBundleExchange.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/2/26.
//

import Foundation

struct PlaylistAggregateExchange: Codable {
    let playlist: PlaylistExchange
    let playistGroupNames: [String]?
    let playlistItems: [PlaylistItemBundleExchange]
}
