//
//  RootView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/1/26.
//

import SwiftData
import SwiftUI
import os

struct RootView: View {
    let appRootManager: AppRootManager
    let modelContext: ModelContext
    
    var body: some View {
        Group {
            switch appRootManager.currentRoot {
            case .splash:
                SplashView()
            case .play:
                SinglePlayerView(modelContext: modelContext)
            case .clipEdit:
                if let clip = appRootManager.editingClip,
                   let source = appRootManager.selectedSource {
                    ClipEditView(clip: clip, source: source)
                } else {
                    SplashView()
                }
            case .playlistPlayer:
                if appRootManager.selectedPlaylist != nil {
                    PlaylistPlayerView()
                }
            case .playlistEditor:
                SplashView()
            case .documents:
                SplashView()
            case .home:
                switch appRootManager.selectedCategory {
                case .collections:
                    CollectionsRootView()
                case .playlists:
                    PlaylistsRootView()
                case .favorites:
                    FavoritesRootView()
                case .recents:
                    RecentsRootView()
                }
            }
        }
    }
}

struct CollectionsRootView: View {
    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            HomeDetailStack {
                CollectionsView()
            }
        }
    }
}

struct PlaylistsRootView: View {
    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            HomeDetailStack {
                PlaylistsView()
            }
        }
    }
}

struct FavoritesRootView: View {
    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            FavoritesView()
        }
    }
}

struct RecentsRootView: View {
    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            RecentsView()
        }
    }
}

private struct HomeDetailStack<Content: View>: View {
    @Environment(AppRootManager.self) private var appRootManager
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        @Bindable var appRootManager = appRootManager
        
        NavigationStack(path: $appRootManager.detailPath) {
            content()
                .navigationDestination(for: DetailRoute.self) { route in
                    let _ = logDestination(route)
                    
                    switch route {
                    case .sources(let collection):
                        SourcesView(collection: collection)
                    case .collectionEdit(let collection):
                        CollectionEditView(collection: collection)
                    case .sourceEdit(let source, let collection):
                        SourceEditView(source: source, collection: collection)
                    case .clipEdit(let clip, let source):
                        ClipEditView(clip: clip, source: source)
                    case .playlistEdit(let playlist):
                        PlaylistEditView(playlist: playlist)
                    }
                }
        }
    }
    private func logDestination(_ route: DetailRoute) {
        switch route {
        case .sources:
            Log.ui.notice("destination - sources")
        case .collectionEdit:
            Log.ui.notice("destination - collectionEdit")
        case .sourceEdit:
            Log.ui.notice("destination - sourceEdit")
        case .clipEdit:
            Log.ui.notice("destination - clipEdit")
        case .playlistEdit:
            Log.ui.notice("destination - playlistEdit")
        }
    }
}
