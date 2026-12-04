//
//  PlaybackSequenceExchange.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct PlaybackSequenceExchange: Codable {
    let playOrder: Int
    let value: Int
    let timesToPlay: Int?
}
