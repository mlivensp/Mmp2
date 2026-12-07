//
//  SourceExport.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct SourceExchange: Codable {
    let id: UUID
    let sourceGroupId: UUID?
    let name: String
    let sortOrder: Int
    let measure1Start: Double?
    let isExpanded: Bool
    let isFavorite: Bool
    let bpm: Int?
    let path: String?
    let duration: Double
    let isArchived: Bool
    let lastPlayed: String?
    let numberTimesPlayed: Int
    let notes: String?
    enum CodingKeys: String, CodingKey {
            case id
            case sourceGroupId
            case name
            case sortOrder
            case measure1Start
            case isExpanded
            case isFavorite
            case bpm
            case path
            case duration
            case isArchived
            case lastPlayed
            case numberTimesPlayed
            case notes
        }}
