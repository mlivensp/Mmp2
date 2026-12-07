//
//  PlaylistExchange.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/2/26.
//

import Foundation

struct PlaylistExchange: Codable {
    let name: String
    let shuffle: Bool
    let defaultSecondsToDelay: Int
    let duration: Double
    let timesToPlay: Int?
    let notes: String?
}
