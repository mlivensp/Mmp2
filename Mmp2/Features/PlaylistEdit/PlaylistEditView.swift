//
//  PlaylistEditView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/7/26.
//

import SwiftData
import SwiftUI

struct PlaylistEditView: View {
    @Environment(\.modelContext) private var context
    let playlist: Playlist
    @State private var playRequest = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Edit Playlist")
                    .font(.largeTitle)
                    .fontWeight(.semibold)
                
                Button {
                    playRequest += 1
                } label: {
                    Image(systemName: "play.rectangle")
                }
                .padding(.leading, 8)
                .buttonStyle(.plain)
                .font(.title)
                .fontWeight(.bold)
                
                Spacer()
            }
            
            Divider()
            PlaylistEditForm(playlist: playlist, context: context, playRequest: $playRequest)
        }
        .padding(formPadding)
    }
}

//#Preview {
//    PlaylistEditView()
//}
