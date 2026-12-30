//
//  PlaylistGroupEditView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/25/26.
//

import SwiftData
import SwiftUI

struct PlaylistGroupEditView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var vm: ViewModel
    
    init(playlistGroup: PlaylistGroup, modelContext: ModelContext) {
        _vm = State(initialValue: PlaylistGroupEditView.ViewModel(playlistGroup: playlistGroup, modelContext: modelContext))
    }
    var body: some View {
        VStack(alignment: .leading) {
            Text("Group")
                .font(.headline)
            
            Divider()
            
            ErrorFieldContainer(
                hasError: vm.nameError != nil,
                errorMessage: vm.nameError
            ) {
                Text("Name")
                TextField("", text: $vm.nameString)
                
            }
            
            HStack {
                Spacer()
                
                Button("Cancel", role: .cancel) {
                    dismiss()
                }
                Button("Done") {
                    vm.save()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .padding(formPadding)
    }
}

//#Preview {
//    PlaylistGroupEditView()
//}
