//
//  PlaylistGroupSection.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/30/26.
//

import SwiftUI

struct PlaylistGroupSection: View {
    let wrapper: TopLevelPlaylistGroup
    let onPlaylistTapped: (Playlist) -> Void
    let onEditPlaylistGroup: (PlaylistGroup) -> Void
    let onDeletePlaylistGroup: (PlaylistGroup) -> Void
    let onDeletePlaylist: (Playlist) -> Void
    let appRootManager: AppRootManager
    
    var body: some View {
        DisclosureGroup(isExpanded: Binding(
            get: { wrapper.playlistGroup.isExpanded },
            set: { wrapper.playlistGroup.isExpanded = $0 }
        )) {
            ForEach(wrapper.playlists) { playlistWrapper in
                PlaylistSection(
                    wrapper: playlistWrapper,
                    onPlaylistTapped: onPlaylistTapped,
                    onDelete: onDeletePlaylist,
                    appRootManager: appRootManager
                )
            }
        } label: {
            Label(wrapper.playlistGroup.primitiveName,
                  systemImage: "music.note.square.stack")
            .contextMenu {
                Button {
                    onEditPlaylistGroup(wrapper.playlistGroup)
                } label: {
                    Label("Edit Group", systemImage: "pencil")
                }
                Button {
                    onDeletePlaylistGroup(wrapper.playlistGroup)
                } label: {
                    Label("Delete Group", systemImage: "trash")
                }
            }
        }
    }
}

//#Preview {
//    PlaylistGroupSection()
//}
