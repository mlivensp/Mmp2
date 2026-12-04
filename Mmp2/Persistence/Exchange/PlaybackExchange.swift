//
//  PlaybackExport.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct PlaybackExchange: Codable {
    let timesToPlay: Int?
    let constant: PlaybackConstantExchange?
    let progression: PlaybackProgressionExchange?
    let sequences: [PlaybackSequenceExchange]?
}
