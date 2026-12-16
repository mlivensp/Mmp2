//
//  CollectionsView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 9/13/26.
//

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct CollectionsView: View {
    @Environment(AppRootManager.self) var appRootManager
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MediaCollection.name_normalized) private var mediaCollections: [MediaCollection]
    
    @State private var isPresentingFileImporter: Bool = false
    @State private var isImporting: Bool = false
    @State private var isLocatingSource: Bool = false
    @State private var isDeletingCollection: Bool = false
    @State private var collectionToDelete: MediaCollection?
    
    var body: some View {
        VStack {
            HStack {
                Text("Collections")
                    .font(.largeTitle)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, formPadding)
                
                Spacer()
                
                Button {
                    let mediaCollection = MediaCollection.makeDraft();
                    appRootManager.editCollection(mediaCollection)
                } label: {
                    Image(systemName: "plus")
                }
                .padding(.trailing, 4)
            }
            
            Divider()
            
            List {
                ForEach(mediaCollections) { mediaCollection in
                    NavigationLink(value: DetailRoute.sources(mediaCollection)) {
                        Text(mediaCollection.primitiveName)
                            .font(.title3)
                            .contextMenu {
                                Button {
                                    appRootManager.editCollection(mediaCollection)
                                } label: {
                                    Label("Edit Collection", systemImage: "pencil")
                                }
                                
                                Divider()
                                
                                Button {
                                    collectionToDelete = mediaCollection
                                    isDeletingCollection = true
                                } label: {
                                    Label("Delete Collection", systemImage: "trash")
                                }
                            }
                    }
                }
                .onDelete(perform: deleteItems)
                .alert(
                    "Delete Collection",
                    isPresented: $isDeletingCollection) {
                        Button("Delete", role: .destructive) {
                            if let mediaCollection = collectionToDelete {
                                modelContext.delete(mediaCollection)
                                collectionToDelete = nil
                            }
                        }
                        
                        Button("Cancel", role: .cancel) {
                            collectionToDelete = nil
                        }
                    } message: {
                        if let mediaCollection = collectionToDelete {
                            Text(
                                "Delete \(mediaCollection.primitiveName)? This cannot be undone."
                            )
                        }
                    }
            }
        }
        .navigationTitle("Collections")
    }
    
    private func deleteItems(offsets: IndexSet) {
        //        withAnimation {
        //            for index in offsets {
        //                modelContext.delete(items[index])
        //            }
        //        }
    }
}

fileprivate struct NavigationViewWrapper<Content: View>: View {
    let content: () -> Content
    
    var body: some View {
#if os(macOS)
        NavigationSplitView {
            content()
        } detail: {
            Text("Select an item")
        }
#else
        content()
#endif
    }
}

#Preview {
    CollectionsView()
}
