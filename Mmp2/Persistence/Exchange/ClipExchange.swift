//
//  ClipExchange.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct ClipExchange: Codable {
    let id: UUID
    let name: String
    let startTime: Double
    let endTime: Double
    let firstMeasure: Int?
    let lastMeasure: Int?
    let isFavorite: Bool
    let bpm: Int?
    let duration: Double
    let lastPlayed: String?
    let numberTimesPlayed: Int
    let notes: String?
}
