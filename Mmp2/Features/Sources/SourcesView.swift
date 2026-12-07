//
//  SourcesView.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 9/13/26.
//

import os
import SwiftUI

struct SourcesView: View {
    @Environment(AppRootManager.self) private var appRootManager

    let collection: MediaCollection

    var body: some View {
        VStack {
            Text(collection.primitiveName)
                .font(.largeTitle)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, formPadding)
            
            SourcesList(
                collection: collection,
                onSourceTapped: { appRootManager.play(source: $0) },
                onClipTapped:   { appRootManager.play(clip: $0) }
            )
            .id(appRootManager.sourcesListRevision)
        }
        .navigationTitle(collection.primitiveName)
    }
}

#Preview {
    SourcesView(collection: MediaCollection.makeDraft(name: "Collection"))
}
