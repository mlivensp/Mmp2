//
//  ClipEditView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/2/26.
//

import SwiftData
import SwiftUI

struct ClipEditView: View {
    @Environment(\.modelContext) private var context
    
    let clip: Clip
    let source: Source
    
    @State private var playRequest = 0
    @State private var pathIsValid = false

   var body: some View {
       VStack(spacing: 0) {
           HStack {
               Text("Edit Clip")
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
               .disabled(clip.source.pathIsValid == false)
               
               Spacer()
           }
           
           Divider()
           
           ClipEditForm(clip: clip, source: source, context: context, playRequest: $playRequest)
       }
       .padding(formPadding)
    }
}

//#Preview {
//    ClipEditView()
//}
