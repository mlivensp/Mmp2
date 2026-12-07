//
//  ExportFile.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct ExchangeFile: Codable {
    let os: String
    let version: VersionInfo?
    let settings: SettingsExchange
    let mediaCollections: [MediaCollectionAggregateExchange]
    let playlistGroups: [PlaylistGroupExchange]
    let playlists: [PlaylistAggregateExchange]
}

struct ExchangeFileV1: Codable {
    let os: String
    let version: VersionInfo?
    let settings: SettingsExchange
    let mediaCollections: [MediaCollectionAggregateExchange]
    let playlistGroups: [PlaylistGroupExchange]
    let playlists: [PlaylistAggregateExchange]
}
