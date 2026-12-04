//
//  PlaylistItemExchange.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/2/26.
//

import Foundation

struct PlaylistItemExchange: Codable {
    let sourceId: UUID?
    let clipId: UUID?
    let playOrder: Int
    let secondsToDelayOverride: Int?
}
