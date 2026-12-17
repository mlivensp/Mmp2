//
//  NotesSheet.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/16/26.
//

import SwiftUI

struct NotesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var localText: String
    @Binding private var notes: String
    
    init(_ notes: Binding<String>) {
        _localText = State(initialValue: notes.wrappedValue)
        _notes = notes
    }
    
    var body: some View {
        VStack {
            Text("Notes")
                .font(.title)
            Divider()
            TextEditor(text: $localText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            Spacer()
            
            HStack {
                Spacer()
                
                Button("Cancel", role: .cancel) {
                    dismiss()
                }

                Button("Done") {
                    _notes.wrappedValue = _localText.wrappedValue
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .frame(width: 600, height: 400)
        .padding(formPadding)
    }
}

//#Preview {
//    @State var text: String = ""
//    NotesSheet($text)
//}
