//
//  CollectionEditForm.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/6/26.
//

import SwiftData
import SwiftUI

struct CollectionEditForm: View {
    @Environment(AppRootManager.self) private var appRootManager
    @Environment(\.dismiss) private var dismiss

    @State private var vm: CollectionEditView.ViewModel
    
    init(collection: MediaCollection, context: ModelContext) {
        _vm = State(initialValue: CollectionEditView.ViewModel(collection: collection, context: context))
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Name") {
                    ErrorFieldContainer(
                        hasError: vm.nameError != nil,
                        errorMessage: vm.nameError
                    ) {
                        TextField("", text: $vm.nameString)
                    }
                }
                
                Section("Name Normalized") {
                    Text(vm.mediaCollection.name_normalized)
                }

                Section("Notes") {
                    TextField("", text: $vm.notes)
                }
            }
            .padding(.bottom, 8)
            
            Divider()

            CollectionEditSourceListView(
                vm: vm
            ) { source in
                vm.beginAddingSource(source, revision: appRootManager.sourcesListRevision)
                appRootManager.editSource(
                    source,
                    in: vm.mediaCollection
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.top, 8)

            Divider()

            HStack {
                Spacer()

                Button("Cancel") {
                    dismiss()
                }

                Button("Done") {
                    do {
                        if try vm.save() {
                            dismiss()
                        }
                    } catch {
                        let _ = print(error.localizedDescription)
                        // TODO: notify user
                    }
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .onAppear {
            vm.finishAddingSource(revision: appRootManager.sourcesListRevision)
        }
        .onChange(of: appRootManager.sourcesListRevision) {
            vm.finishAddingSource(revision: appRootManager.sourcesListRevision)
        }
    }
}

//#Preview {
//    CollectionEditForm()
//}
