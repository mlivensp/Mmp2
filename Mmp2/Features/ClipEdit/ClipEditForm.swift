//  ClipEditView.swift
//  Mmp2
//
//  Created by Assistant

import SwiftData
import SwiftUI
import os

struct ClipEditForm: View {
    @Environment(AppRootManager.self) private var appRootManager
    @Environment(\.dismiss) private var dismiss
    
    @Binding private var playRequest: Int

    @State private var vm: ClipEditView.ViewModel
    @State private var isPresentingNotes = false
    @State private var navigationGuard = NavigationGuard()

    init(clip: Clip, source: Source, context: ModelContext, playRequest: Binding<Int>) {
        _vm = State(initialValue: ClipEditView.ViewModel(clip: clip, source: source, context: context))
        _playRequest = playRequest
    }
    
    var body: some View {
        ScrollView {
            Form {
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
                    hasError: false,
                    errorMessage: ""
                ) {
                    HStack {
                        Toggle(isOn: $vm.measureMode) {
                            Text("Measure Mode")
                        }
                    }
                }
                
                if vm.measureMode == false {
                    ErrorFieldContainer(
                        hasError: vm.startSecondsError != nil,
                        errorMessage: vm.startSecondsError
                    ) {
                        HStack {
                            Text("Start")
                            TextField("", text: $vm.startTimeString)
                                .frame(width: timespanFieldWidth)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    
                    ErrorFieldContainer(
                        hasError: vm.endSecondsError != nil,
                        errorMessage: vm.endSecondsError
                    ) {
                        HStack {
                            Text("End")
                            TextField("", text: $vm.endTimeString)
                                .frame(width: timespanFieldWidth)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                } else {
                    ErrorFieldContainer(
                        hasError: vm.firstMeasureError != nil,
                        errorMessage: vm.firstMeasureError
                    ) {
                        HStack {
                            Text("First Measure")
                            TextField("", text: $vm.startMeasureString)
                                .frame(width: numericFieldWidth)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    
                    ErrorFieldContainer(
                        hasError: vm.lastMeasureError != nil,
                        errorMessage: vm.lastMeasureError
                    ) {
                        HStack {
                            Text("Last Measure")
                            TextField("", text: $vm.endMeasureString)
                                .frame(width: numericFieldWidth)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
                
                ErrorFieldContainer(
                    hasError: false,
                    errorMessage: ""
                ) {
                    HStack {
                        Toggle(isOn: $vm.isFavorite) {
                            Text("Favorite")
                        }
                    }
                }
                
                Text("Playback")
                    .font(.headline)
                
                PlaybackEditView(vm: vm.playbackVM)

                Section {
                    HStack {
                        Spacer()

                        Button("Cancel", role: .cancel) {
                            navigationGuard.requestCancel(
                                isDirty: vm.isDirty || vm.clip.isNew,
                                discard: {
                                    vm.discardChanges()
                                },
                                navigate: {
                                    exit()
                                }
                            )
                        }
                        
                        Button("Done") {
                            requestNavigation {
                                exit()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button {
                    navigationGuard.requestCancel(
                        isDirty: vm.isDirty || vm.clip.isNew,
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
        .onChange(of: playRequest) { _, _ in
            requestNavigation {
                appRootManager.play(clip: vm.clip)
            }
        }
        .sheet(isPresented: $isPresentingNotes) {
            NotesSheet($vm.notes)
        }
        .navigationGuard(navigationGuard)
    }
    
    /// Leaves the editor, whichever way we got here.
    private func exit() {
        if appRootManager.currentRoot == .clipEdit {
            // Came from SinglePlayerView: go back to the player.
            appRootManager.editingClip = nil
            appRootManager.currentRoot = .play
        } else {
            // Came from the sources list in .home.
            appRootManager.selectedCategory = .collections
            dismiss() // keep this if you were already calling it there
        }
    }
    
    private func requestNavigation(
        _ navigate: @escaping () -> Void
    ) {
        navigationGuard.requestNavigation(
            isDirty: vm.isDirty || vm.clip.isNew,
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

#if DEBUG
//#Preview {
//    // Dummy clip for preview
//    let dummyPlayback = Playback(timesToPlay: 1)
//    let dummyClip = Clip(source: nil, name: "Sample Clip", startSeconds: 10, endSeconds: 20, startMeasure: 1, endMeasure: 4, isFavorite: false, notes: "Sample", playback: dummyPlayback)
//    
//    let dummySourcePlayback = Playback(timesToPlay: 1)
//    let dummySource = Source(name: "Sample Source", sortOrder: 0, measure1Start: nil, isFavorite: false, isExpanded: false, notes: nil, playback: dummySourcePlayback, sourceGroup: nil)
//    return ClipEditView(clip: dummyClip, source: dummySource)
//}
#endif
