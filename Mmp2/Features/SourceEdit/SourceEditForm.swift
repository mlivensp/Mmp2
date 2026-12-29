//
//  SourceEditForm.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/5/26.
//

import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SourceEditForm: View {
    @Environment(AppRootManager.self) private var appRootManager
    @Environment(\.dismiss) private var dismiss
    
    @Binding private var playRequest: Int
    
    @State private var vm: SourceEditView.ViewModel
    @State private var presentSourcePicker = false
    @State private var showingAddGroupSheet = false
    @State private var isPresentingNotes = false
    @State private var navigationGuard = NavigationGuard()

    init(source: Source, collection: MediaCollection, context: ModelContext, playRequest: Binding<Int>) {
        _vm = State(initialValue: SourceEditView.ViewModel(source: source, collection: collection, context: context))
        self._playRequest = playRequest
    }
    
    var body: some View {
        ScrollView {
            Form {
                VStack {
                    ErrorFieldContainer(
                        hasError: false,
                        errorMessage: nil) {
                            HStack {
                                Text("Path")
                                
                                Button {
                                    presentSourcePicker = true
                                } label: {
                                    Text("Browse")
                                }
                                .buttonStyle(.borderedProminent)
                                
                                Spacer()
                            }
                        }
                        .padding(.top, 4)
                    TextEditor(text: $vm.path)   // wraps + grows
                        .disabled(true)        // if you want it read-only
                }
                 
                ErrorFieldContainer(
                    hasError: vm.nameError != nil,
                    errorMessage: vm.nameError
                ) {
                    HStack {
                        Text("Name")
                        TextField("", text: $vm.name)
                        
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
                
                Text(vm.lastPlayedInfo)

                ErrorFieldContainer(
                    hasError: false,
                    errorMessage: nil
                ) {
                    HStack {
                        Text("Duration")
                        TextField("", text: $vm.durationString)
                            .disabled(true)
                            .frame(width: timespanFieldWidth)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                ErrorFieldContainer(
                    hasError: vm.bpmError != nil,
                    errorMessage: vm.bpmError
                ) {
                    HStack {
                        Text("BPM")
                        TextField("", text: $vm.bpmString)
                            .frame(width: numericFieldWidth)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                ErrorFieldContainer(
                    hasError: vm.measure1StartError != nil,
                    errorMessage: vm.measure1StartError
                ) {
                    HStack {
                        Text("Measure 1 Start")
                        TextField("", text: $vm.measure1StartString)
                            .frame(width: timespanFieldWidth)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Toggle(isOn: $vm.isFavorite) {
                    Text("Favorite")
                }
                
                ErrorFieldContainer(
                    hasError: vm.groupError != nil,
                    errorMessage: vm.groupError
                ) {
                    HStack {
                        Text("Group")
                        TextField("", text: $vm.sourceGroupText)
                            .disabled(true)
                        Button {
                            showingAddGroupSheet = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                    .sheet(isPresented: $showingAddGroupSheet) {
                        SourceGroupPickerSheet(sourceVM: vm, context: vm.context)
                    }
                }

                
                Section("Playback") {
                    PlaybackEditView(vm: vm.playbackVM)
                }
                
                Section {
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
                                appRootManager.sourcesDidChange()
                                dismiss()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
            .scrollContentBackground(.hidden)   // optional, but recommended
            .onChange(of: playRequest) { _, _ in
                requestNavigation {
                    appRootManager.play(source: vm.source)
                }
            }
            .fileImporter(isPresented: $presentSourcePicker,
                          allowedContentTypes: [.audio, .video, .movie]) { result in
                switch result {
                case .success(let url):
                        Task {
                            do {
                                let duration = try await vm.selectSourceFile(url: url)
                                vm.duration = duration
                            } catch {
                                print("Failed to select source: \(error.localizedDescription)")
                            }
                        }

                    case .failure(let error):
                        print("File selection failed: \(error.localizedDescription)")
                    }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button {
                    navigationGuard.requestCancel(
                        isDirty: vm.isDirty || vm.source.isNew,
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
        .sheet(isPresented: $isPresentingNotes) {
            NotesSheet($vm.notes)
        }
        .navigationGuard(navigationGuard)
    }
    
    private func requestNavigation(
        _ navigate: @escaping () -> Void
    ) {
        navigationGuard.requestNavigation(
            isDirty: vm.isDirty || vm.source.isNew,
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
//    SourceEditForm()
//}
