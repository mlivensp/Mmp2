//
//  SourceEditView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/5/26.
//

import SwiftData
import SwiftUI

struct SourceEditView: View {
    @Environment(AppRootManager.self) private var appRootManager
    @Environment(\.modelContext) private var context
    
    let source: Source
    let collection: MediaCollection
    
    @State private var playRequest = 0
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Edit Source")
                    .font(.largeTitle)
                    .fontWeight(.semibold)
                
                Button {
                    playRequest += 1
                } label: {
                    Image(systemName: "play.rectangle")
                }
                .padding(.leading, 8)
                .buttonStyle(.plain)
                .font(.title)
                .fontWeight(.bold)
                .disabled(source.pathIsValid == false)
                
                Spacer()
            }
            Divider()
            SourceEditForm(source: source, collection: collection, context: context, playRequest: $playRequest)
                .navigationTitle("Edit Source")
        }
        .padding(formPadding)
    }
}

//#Preview {
//    SourceEditView()
//}
