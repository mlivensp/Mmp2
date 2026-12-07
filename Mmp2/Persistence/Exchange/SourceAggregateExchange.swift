//
//  SourceBundleExchange.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct SourceAggregateExchange: Codable {
    let source: SourceExchange
    let playback: PlaybackExchange
    let clips: [ClipAggregateExchange]?
}
