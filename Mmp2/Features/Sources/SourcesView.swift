//
//  SourcesView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 9/13/26.
//

import os
import SwiftUI
import SwiftData

struct SourcesView: View {
    @Environment(AppRootManager.self) private var appRootManager
    @Environment(\.modelContext) private var modelContext
    
    let collection: MediaCollection
    
    @State var sourceToDelete: Source?
    @State var isDeletingSource = false
    
    @State var clipToDelete: Clip?
    @State var isDeletingClip = false
    
    var body: some View {
        VStack {
            Text(collection.primitiveName)
                .font(.largeTitle)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, formPadding)
            
            SourcesList(
                collection: collection,
                onSourceTapped: { appRootManager.play(source: $0) },
                onAddClip: { source in
                    let clip = Clip.makeDraft(source: source)
                    appRootManager.editClip(clip, of: source)
                },
                onSourceEdit: { source in
                    appRootManager.editSource(source, in: source.mediaCollection) },
                onSourceDelete: { source in
                    sourceToDelete = source
                    isDeletingSource = true
                },
                onClipTapped:   { appRootManager.play(clip: $0) },
                onClipEdit: { clip in
                    appRootManager.editClip(clip, of: clip.source) },
                onClipDelete: { clip in
                    clipToDelete = clip
                    isDeletingClip = true
                }
            )
            .id(appRootManager.sourcesListRevision)
        }
        .navigationTitle(collection.primitiveName)
        .alert(
            "Delete Source",
            isPresented: $isDeletingSource) {
                Button("Delete", role: .destructive) {
                    if let source = sourceToDelete {
                        modelContext.delete(source)
                        sourceToDelete = nil
                    }
                }
                
                Button("Cancel", role: .cancel) {
                    sourceToDelete = nil
                }
            } message: {
                if let source = sourceToDelete {
                    Text(
                        "Delete \(source.primitiveName)? This cannot be undone."
                    )
                }
            }
            .alert(
                "Delete Clip",
                isPresented: $isDeletingClip) {
                    Button("Delete", role: .destructive) {
                        if let clip = clipToDelete {
                            modelContext.delete(clip)
                            clipToDelete = nil
                        }
                    }
                    
                    Button("Cancel", role: .cancel) {
                        clipToDelete = nil
                    }
                } message: {
                    if let clip = clipToDelete {
                        Text(
                            "Delete \(clip.primitiveName)? This cannot be undone."
                        )
                    }
                }
    }
}

#Preview {
    SourcesView(
        collection: MediaCollection.makeDraft(name: "Collection"))
}
