//
//  PlaybackProgressionExchange.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct PlaybackProgressionExchange: Codable {
    let start: Int
    let increment: Int
    let max: Int
    let timesToPlayEach: Int
}
