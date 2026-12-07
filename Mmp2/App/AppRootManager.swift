//
//  AppRootManager.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 9/13/26.
//

import Foundation
import SwiftUI
import os

enum DetailRoute: Hashable {
    case collectionEdit(MediaCollection)
    case sourceEdit(Source, MediaCollection)
    case clipEdit(Clip, Source)
    case playlistEdit(Playlist)
}

@Observable
final class AppRootManager {
    static let shared = AppRootManager()
    
    var currentRoot: AppRoot = .splash
    var selectedCategory: AppCategory = .collections {
        didSet {
            if selectedCategory != oldValue {
                resetDetailPath()
            }
        }
    }
    
    var selectedMediaCollection: MediaCollection?
    var selectedSource: Source?
    var selectedClip: Clip?
    var selectedPlaylist: Playlist?
    var sourcesListRevision = UUID()
    
    var editingClip: Clip?
    
    var showImportCatalog = false
    var showLocateSources = false
    
    var showExportCatalog = false
    var exportDocument: ExchangeDocument?
    
    enum AppRoot {
        case splash
        case home
        case play
        case playlistPlayer
        case playlistEditor
        case documents
        case clipEdit
    }

    enum AppCategory: String, CaseIterable, Identifiable {
        case collections = "Collections"
        case playlists = "Playlists"
        case recents = "Recents"
        case favorites = "Favorites"

        var id: Self { self }
    }
    
    private init() { }
    
    // MARK: Navigation helpers
    
    /// Navigation stack contents for the selected home view's detail column.
    var detailPath = NavigationPath()
    
    private func resetDetailPath() {
        Log.ui.notice("resetDetailPath")
        detailPath = NavigationPath()
    }
    
    /// Called when the user picks a different collection: show its sources.
    func selectCollection(_ collection: MediaCollection?) {
        Log.ui.notice("selectCollection - \(collection?.primitiveName ?? "<nil>")")
        selectedMediaCollection = collection
        resetDetailPath()
    }
    
    func editCollection(_ collection: MediaCollection) {
        Log.ui.notice("editCollection - \(collection.primitiveName)")
//        selectedMediaCollection = collection
        resetDetailPath()
        detailPath.append(DetailRoute.collectionEdit(collection))
    }
    
    func editSource(_ source: Source, in collection: MediaCollection) {
        Log.ui.notice("editSource - \(source.primitiveName)")
        detailPath.append(DetailRoute.sourceEdit(source, collection))
    }
    
    func editClip(_ clip: Clip, of source: Source) {
        Log.ui.notice("editClip - \(clip.primitiveName)")
        detailPath.append(DetailRoute.clipEdit(clip, source))
    }
    
    func editPlaylist(_ playlist: Playlist) {
        resetDetailPath()
        detailPath.append(DetailRoute.playlistEdit(playlist))
    }
    
    func play(source: Source) {
        selectedSource = source
        selectedClip = nil
        currentRoot = .play
    }
    
    func play(clip: Clip) {
        selectedSource = nil
        selectedClip = clip
        currentRoot = .play
    }
    
    func play(playlist: Playlist) {
        selectedPlaylist = playlist
        currentRoot = .playlistPlayer
    }
}
