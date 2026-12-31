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
    
    let modelContext: ModelContext
    
    @State private var vm: CollectionEditView.ViewModel
    @State private var navigationGuard = NavigationGuard()
    
    @State private var selectedSource: Source?
    @State private var isDeletingSource = false
    
    @State private var isEditingSourceGroup = false
    @State private var isDeletingSourceGroup = false
    @State private var selectedSourceGroup: SourceGroup?
    @State private var isPresentingNotes = false
    
    init(collection: MediaCollection, modelContext: ModelContext) {
        self.modelContext = modelContext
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
            } onDeleteSource: { source in
                selectedSource = source
                isDeletingSource = true
            } onPlaySource: { source in
                requestNavigation {
                    appRootManager.play(source: source)
                }
            } onEditSourceGroup: { sourceGroup in
                selectedSourceGroup = sourceGroup
                isEditingSourceGroup = true
            } onDeleteSourceGroup: { sourceGroup in
                selectedSourceGroup = sourceGroup
                isDeletingSourceGroup = true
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
            if let sourceGroup = selectedSourceGroup {
                SourceGroupEditView(sourceGroup: sourceGroup, sourceGroups: vm.mediaCollection.sourceGroups)
            }
        }
        .alert(
            "Delete Source",
            isPresented: $isDeletingSource) {
                Button("Delete", role: .destructive) {
                    if let source = selectedSource {
                        vm.removeSource(source)
                        selectedSourceGroup = nil
                    }
                }
                
                Button("Cancel", role: .cancel) {
                    selectedSource = nil
                }
            } message: {
                if let source = selectedSource {
                    Text(
                        "Delete \(source.primitiveName)? This cannot be undone."
                    )
                }
            }
        .alert(
            "Delete Group",
            isPresented: $isDeletingSourceGroup) {
                Button("Delete", role: .destructive) {
                    if let sourceGroup = selectedSourceGroup {
                        modelContext.delete(sourceGroup)
                        selectedSourceGroup = nil
                    }
                }
                
                Button("Cancel", role: .cancel) {
                    selectedSourceGroup = nil
                }
            } message: {
                if let sourceGroup = selectedSourceGroup {
                    Text(
                        "Delete \(sourceGroup.primitiveName)? Items in the group will not be deleted. This cannot be undone."
                    )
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
