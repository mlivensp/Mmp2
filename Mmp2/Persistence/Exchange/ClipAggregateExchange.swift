//
//  ClipBundleExchange.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct ClipAggregateExchange: Codable {
    let clip: ClipExchange
    let playback: PlaybackExchange
}
