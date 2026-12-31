//
//  CollectionEditSourceListView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/6/26.
//

import os
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct CollectionEditSourceListView: View {
    @Environment(AppRootManager.self) private var appRootManager
    
    @State fileprivate var selectedRow: CollectionRow?
    @State fileprivate var isAddFolderPresented = false
    
    let vm: CollectionEditView.ViewModel
    let onAddSource: (Source) -> Void
    let onEditSource: (Source) -> Void
    let onDeleteSource: (Source) -> Void
    let onPlaySource: (Source) -> Void
    let onEditSourceGroup: (SourceGroup) -> Void
    let onDeleteSourceGroup: (SourceGroup) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Sources")
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal)
            
            Divider()
            
            HStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(vm.topLevelRows) { row in
                            
                            VStack(alignment: .leading, spacing: 4) {
                                switch row {
                                    
                                case .group(let group):
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        
                                        HStack {
                                            Text(group.primitiveName)
                                                .font(.headline)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .padding(4)
                                                .background(
                                                    selectedRow == .group(group)
                                                    ? Color.accentColor.opacity(0.2)
                                                    : Color.clear
                                                )
                                                .onTapGesture {
                                                    selectedRow = .group(group)
                                                }
                                        }
                                        
                                        ForEach(
                                            vm.sources(in: group)
                                        ) { source in
                                            HStack {
                                                Text(source.primitiveName)
                                                    .font(.title3)
                                                    .padding(.leading, 24)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                    .padding(4)
                                                    .background(
                                                        selectedRow == .groupedSource(source)
                                                        ? Color.accentColor.opacity(0.2)
                                                        : Color.clear
                                                    )
                                                    .onTapGesture {
                                                        selectedRow = .groupedSource(source)
                                                    }
                                            }
                                        }
                                    }
                                    
                                case .ungroupedSource(let source):
                                    HStack {
                                        Text(source.primitiveName)
                                            .font(.title3)
                                            .padding(.leading, 4)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(4)
                                            .background(
                                                selectedRow == .ungroupedSource(source)
                                                ? Color.accentColor.opacity(0.2)
                                                : Color.clear
                                            )
                                            .onTapGesture {
                                                selectedRow = .ungroupedSource(source)
                                            }
                                    }
                                    
                                case .groupedSource:
                                    EmptyView()
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                Divider()
                
                toolbar
                    .frame(width: 20)
                    .padding([.leading, .trailing], formPadding)
            }
            .fileImporter(
                isPresented: $isAddFolderPresented,
                allowedContentTypes: [.folder],
                allowsMultipleSelection: false) { result in
                    switch result {
                    case .success(let url):
                        guard let url = url.first else { return }
                        Task {
                            do {
                                try await vm.addSourcesInFolder(in: url)
                            } catch {
                                let message = "Error adding sources from folder: \(error.localizedDescription)"
                                Log.filesystem.error("\(message)")
                                appRootManager.errorMessage = message
                            }
                        }
                    case .failure(let error):
                        let message = "Error encountered: \(error.localizedDescription)"
                        Log.filesystem.error("\(message)")
                        appRootManager.errorMessage = message
                    }
                }
        }
    }
}

private extension CollectionEditSourceListView {
    
    var toolbar: some View {
        
        VStack(spacing: 8) {
            
            Button {
                let sortOrder =
                (vm.mediaCollection.sources.map(\.sortOrder).max() ?? 0) + 1
                
                let newSource =
                Source.makeDraft(sortOrder: sortOrder, mediaCollection: vm.mediaCollection)
                
                onAddSource(newSource)
            } label: {
                Image(systemName: "plus")
            }
            
            Button {
                isAddFolderPresented = true
            } label: {
                Image(systemName: "folder.badge.plus")
            }
            
            Button {
                guard let selectedRow else { return }
                switch selectedRow {
                case .group(let sourceGroup):
                    onEditSourceGroup(sourceGroup)
                case .groupedSource(let source):
                    onEditSource(source)
                case .ungroupedSource(let source):
                    onEditSource(source)
                }
            } label: {
                Image(systemName: "pencil")
            }
            .padding(.top, 24)
            .disabled(selectedRow == nil)

            Button {
                guard let row = selectedRow else { return }
                switch row {
                    
                case .group(_):
                    return
                case .groupedSource(let source):
                    onPlaySource(source)
                case .ungroupedSource(let source):
                    onPlaySource(source)
                }
            } label: {
                Image(systemName: "play")
            }
            .padding(.top, 24)
            .disabled(selectedRow == nil || {
                if case .group = selectedRow {
                    return true
                }
                return false
            }())

            Button {
                guard let row = selectedRow else {
                    return
                }
                
                vm.moveUp(row)
                
            } label: {
                Image(systemName: "arrow.up")
            }
            .padding(.top, 16)
            .disabled(
                selectedRow == nil ||
                selectedRow == vm.topLevelRows.first
            )

            Button {
                guard let row = selectedRow else {
                    return
                }
                
                vm.moveDown(row)
                
            } label: {
                Image(systemName: "arrow.down")
            }
            .disabled(
                selectedRow == nil ||
                selectedRow == vm.topLevelRows.last
            )
            
            Button {
                guard let row = selectedRow else {
                    return
                }
                
                switch row {
                case .group(let sourceGroup):
                    onDeleteSourceGroup(sourceGroup)
                case .groupedSource(let source):
                    onDeleteSource(source)
                case .ungroupedSource(let source):
                    onDeleteSource(source)
                }
            } label: {
                Image(systemName: "trash")
            }
            .disabled(selectedRow == nil)
            .padding(.top, 24)

            Spacer()
        }
        .padding()
    }
}
