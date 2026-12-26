//
//  CollectionEditForm.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/6/26.
//

import SwiftData
import SwiftUI
import os

struct CollectionEditForm: View {
    @Environment(AppRootManager.self) private var appRootManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var vm: CollectionEditView.ViewModel
    @State private var navigationGuard = NavigationGuard()
    
    @State private var isEditingSourceGroup = false
    @State private var selectedSourceGroupRow: CollectionRow?
    @State private var isPresentingNotes = false
    
    init(collection: MediaCollection, modelContext: ModelContext) {
        _vm = State(initialValue: CollectionEditView.ViewModel(collection: collection, modelContext: modelContext))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Form {
                ErrorFieldContainer(
                    hasError: vm.nameError != nil,
                    errorMessage: vm.nameError
                ) {
                    HStack {
                        Text("Name")
                        TextField("", text: $vm.nameString)
                        
                        Spacer()
                        
                        Button {
                            isPresentingNotes = true
                        } label: {
                            Image(systemName: "text.page")
                                .background(notePadColor.opacity(0.8))
                                .font(.title3)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.bottom, 8)
            
            Divider()
            
            CollectionEditSourceListView(vm: vm) { source in
                requestNavigation {
                    vm.beginAddingSource(
                        source,
                        revision: appRootManager.sourcesListRevision
                    )
                    
                    appRootManager.editSource(
                        source,
                        in: vm.mediaCollection
                    )
                }
            } onEditSource: { source in
                requestNavigation {
                    appRootManager.editSource(source, in: source.mediaCollection)
                }
            } onPlaySource: { source in
                requestNavigation {
                    appRootManager.play(source: source)
                }
            } onEditSourceGroup: { collectionRow in
                selectedSourceGroupRow = collectionRow
                isEditingSourceGroup = true
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.top, 8)
            
            Divider()
            
            HStack {
                Spacer()
                
                Button("Cancel", role: .cancel) {
                    navigationGuard.requestCancel(
                        isDirty: vm.isDirty || vm.mediaCollection.isNew,
                        discard: {
                            vm.discardChanges()
                        },
                        navigate: {
                            dismiss()
                        }
                    )
                }
                Button("Done") {
                    requestNavigation {
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button {
                    navigationGuard.requestCancel(
                        isDirty: vm.isDirty || vm.mediaCollection.isNew,
                        discard: {
                            vm.discardChanges()
                        },
                        navigate: {
                            dismiss()
                        }
                    )
                } label: {
                    Label("Back", systemImage: "chevron.left")
                }
            }
        }
        .navigationGuard(navigationGuard)
        .onAppear {
            vm.finishAddingSource(revision: appRootManager.sourcesListRevision)
        }
        .onChange(of: appRootManager.sourcesListRevision) {
            vm.finishAddingSource(revision: appRootManager.sourcesListRevision)
        }
        .sheet(isPresented: $isPresentingNotes) {
            NotesSheet($vm.notes)
        }
        .sheet(isPresented: $isEditingSourceGroup) {
            if case .group(let sourceGroup) = selectedSourceGroupRow {
                SourceGroupEditView(sourceGroup: sourceGroup, sourceGroups: vm.mediaCollection.sourceGroups)
            }
        }
    }
    
    private func requestNavigation(
        _ navigate: @escaping () -> Void
    ) {
        navigationGuard.requestNavigation(
            isDirty: vm.isDirty || vm.mediaCollection.isNew,
            isValid: vm.isValid,
            save: {
                try vm.save()
            },
            discard: {
                vm.discardChanges()
            },
            navigate: navigate
        )
    }
}

//#Preview {
//    CollectionEditForm()
//}
