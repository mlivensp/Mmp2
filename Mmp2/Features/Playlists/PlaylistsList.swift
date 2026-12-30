//
//  PlaylistsView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/29/26.
//

import SwiftData
import SwiftUI

struct PlaylistsList: View {
    @Environment(AppRootManager.self) var appRootManager
    @Environment(\.modelContext) private var modelContext
    
    @Query private var playlistGroups: [PlaylistGroup]
    @Query(sort: \Playlist.name_normalized) private var playlists: [Playlist]
    @Query private var groupItems: [PlaylistGroupItem]
    
    let onPlaylistTapped: (Playlist) -> Void
    
    @State private var selectedPlaylistGroup: PlaylistGroup?
    @State private var isEditingPlaylistGroup = false
    @State private var isDeletingPlaylistGroup = false
    @State private var playlistToDelete: Playlist?
    @State private var isDeletingPlaylist = false

    private var topLevelItems: [TopLevelPlaylistItem] {
        var items: [TopLevelPlaylistItem] = []
        
        // 1. Groups
        let groups = playlistGroups.map { group in
            let memberships = groupItems.filter {
                $0.playlistGroup.id == group.id
            }
            
            return TopLevelPlaylistGroup(
                playlistGroup: group,
                playlists: topLevelPlaylists(memberships)
                    .sorted(by: { $0.playlist.primitiveName < $1.playlist.primitiveName })
            )
        }
        
        items += groups.map { .group($0) }
        
        // 2. Ungrouped sources
        let ungrouped = playlists
            .filter { $0.groups.count == 0 }
            .map { TopLevelPlaylist(playlist: $0) }
        
        items += ungrouped.map { .playlist($0) }
        
        return items.sorted {
            if $0.sortLevel1 == $1.sortLevel1 {
                return $0.sortLevel2 < $1.sortLevel2
            }
            
            return $0.sortLevel1 < $1.sortLevel1
        }
    }
    
    private func topLevelPlaylists(_ groupItemss: [PlaylistGroupItem]) -> [TopLevelPlaylist] {
        groupItemss.map { TopLevelPlaylist(playlist: $0.playlist) }
            .sorted(by: {
                if $0.playlist.name_normalized == $1.playlist.name_normalized {
                    return $0.playlist.primitiveName < $1.playlist.primitiveName
                }
            
                return $0.playlist.name_normalized < $1.playlist.name_normalized
            })
    }
    
    var body: some View {
        VStack {
            // the following line establishes a view dependeny on groupItems,
            // forcing the view to redraw when groupItems changes. This happens
            // when a playlist is added to or removed from a playlist group
            let _ = groupItems.count
            
            List {
                ForEach(topLevelItems) { item in
                    switch item {
                    case .group(let wrapper):
                        PlaylistGroupSection(
                            wrapper: wrapper,
                            onPlaylistTapped: onPlaylistTapped,
                            onEditPlaylistGroup: onPlaylistGroupEdit,
                            onDeletePlaylistGroup: onPlaylistGroupDelete,
                            onDeletePlaylist: onPlaylistDelete,
                            appRootManager: appRootManager)
                        .id("\(wrapper.id)-\(wrapper.playlists.count)")
                    case .playlist(let wrapper):
                        PlaylistSection(
                            wrapper: wrapper,
                            onPlaylistTapped: onPlaylistTapped,
                            onDelete: onPlaylistDelete,
                            appRootManager: appRootManager)
                        .id("\(wrapper.id)-\(wrapper.playlist.id)")
                    }
                }
            }
            .listStyle(.sidebar)
            .alert(
                "Delete Playlist Group",
                isPresented: $isDeletingPlaylistGroup) {
                    Button("Delete", role: .destructive) {
                        if let playlistGroup = selectedPlaylistGroup {
                            modelContext.delete(playlistGroup)
                            selectedPlaylistGroup = nil
                        }
                    }
                    
                    Button("Cancel", role: .cancel) {
                        playlistToDelete = nil
                    }
                } message: {
                    if let playlistGroup = selectedPlaylistGroup {
                        Text(
                            "Delete \(playlistGroup.primitiveName)? Playlists in the group will not be deleted. This cannot be undone."
                        )
                    }
                }
            .alert(
                "Delete Playlist",
                isPresented: $isDeletingPlaylist) {
                    Button("Delete", role: .destructive) {
                        if let playlist = playlistToDelete {
                            modelContext.delete(playlist)
                            playlistToDelete = nil
                        }
                    }
                    
                    Button("Cancel", role: .cancel) {
                        playlistToDelete = nil
                    }
                } message: {
                    if let playlist = playlistToDelete {
                        Text(
                            "Delete \(playlist.primitiveName)? This cannot be undone."
                        )
                    }
                }
                .sheet(isPresented: $isEditingPlaylistGroup) {
                    if let selectedPlaylistGroup {
                        PlaylistGroupEditView(playlistGroup: selectedPlaylistGroup, modelContext: modelContext)
                    }
                }
        }
    }
    
    private func onPlaylistGroupEdit(_ playlistGroup: PlaylistGroup) {
        selectedPlaylistGroup = playlistGroup
        isEditingPlaylistGroup = true
    }
    
    private func onPlaylistGroupDelete(_ playlistGroup: PlaylistGroup) {
        selectedPlaylistGroup = playlistGroup
        isDeletingPlaylistGroup = true
    }
    
    private func onPlaylistDelete(_ playlist: Playlist) {
        playlistToDelete = playlist
        isDeletingPlaylist = true
    }
}

//#Preview {
//    PlaylistsView()
//}
