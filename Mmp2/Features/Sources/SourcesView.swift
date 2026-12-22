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
    
    @State var currentSource: Source?
    @State var isDeletingSource = false
    
    @State var currentClip: Clip?
    @State var isDeletingClip = false
    
    @State private var isShowingInvalidPathAlert = false
    
    var body: some View {
        VStack {
            Text(collection.primitiveName)
                .font(.largeTitle)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, formPadding)
            
            SourcesList(
                collection: collection,
                onSourceTapped: { source in
                    if source.pathIsValid {
                        appRootManager.play(source: source)
                    } else {
                        currentSource = source
                        currentClip = nil
                        isShowingInvalidPathAlert = true
                    }
                },
                onAddClip: { source in
                    let clip = Clip.makeDraft(source: source)
                    appRootManager.editClip(clip, of: source)
                },
                onSourceEdit: { source in
                    appRootManager.editSource(source, in: source.mediaCollection)
                },
                onSourceDelete: { source in
                    currentSource = source
                    isDeletingSource = true
                },
                onClipTapped: { clip in
                    if clip.source.pathIsValid {
                        appRootManager.play(clip: clip)
                    } else {
                        currentClip = clip
                        currentSource = nil
                        isShowingInvalidPathAlert = true
                    }
                },
                onClipEdit: { clip in
                    appRootManager.editClip(clip, of: clip.source)
                },
                onClipDelete: { clip in
                    currentClip = clip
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
                    if let source = currentSource {
                        modelContext.delete(source)
                        currentSource = nil
                    }
                }
                
                Button("Cancel", role: .cancel) {
                    currentSource = nil
                }
            } message: {
                if let source = currentSource {
                    Text(
                        "Delete \(source.primitiveName)? This cannot be undone."
                    )
                }
            }
            .alert(
                "Delete Clip",
                isPresented: $isDeletingClip) {
                    Button("Delete", role: .destructive) {
                        if let clip = currentClip {
                            modelContext.delete(clip)
                            currentClip = nil
                        }
                    }
                    
                    Button("Cancel", role: .cancel) {
                        currentClip = nil
                    }
                } message: {
                    if let clip = currentClip {
                        Text(
                            "Delete \(clip.primitiveName)? This cannot be undone."
                        )
                    }
                }
                .alert(
                    "Missing Media",
                    isPresented: $isShowingInvalidPathAlert) {
                        Button("OK", role: .cancel) { }
                    } message: {
                        let name = currentSource?.primitiveName
                            ?? currentClip?.primitiveName
                            ?? "<Unknown Media>"
                        
                        let message = "The media file for \(name) is not available."
                        Text(message)
                    }
    }
}

#Preview {
    SourcesView(
        collection: MediaCollection.makeDraft(name: "Collection"))
}
