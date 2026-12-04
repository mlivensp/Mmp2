//
//  ExportFile.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct ExchangeFile: Codable {
    let os: String
    let version: VersionExchange?
    let settings: SettingsExchange
    let mediaCollections: [MediaCollectionBundleExchange]
    let playlistGroups: [PlaylistGroupExchange]
    let playlists: [PlaylistBundleExchange]
}
