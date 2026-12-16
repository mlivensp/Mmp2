//
//  SourceRow.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 9/13/26.
//

import SwiftUI

struct SourceRow: View {
    let source: Source
    let onAddClip: (Source) -> Void
    let onEdit: (Source) -> Void
    let onDelete: (Source) -> Void

    var body: some View {
        Label {
            Text(source.primitiveName)
                .foregroundStyle(source.pathIsValid ? .primary : .secondary)
        } icon: {
            let systemName: String
            let color: Color
            
            if source.pathIsValid {
                if source.isFavorite {
                    systemName = "heart.fill"
                    color = .red
                } else {
                    systemName = "play.rectangle"
                    color = .primary
                }
            } else {
                systemName = "exclamationmark.triangle.fill"
                color = .yellow
            }
            
            return Image(systemName: systemName)
                .foregroundStyle(color)
        }
        .contextMenu {
            Button {
                onAddClip(source)
            } label: {
                Label("Add Clip", systemImage: "plus.viewfinder")
            }
            
            Button {
                onEdit(source)
            } label: {
                Label("Edit Source", systemImage: "pencil")
            }
            
            Divider()
            
            Button {
                onDelete(source)
            } label: {
                Label("Delete Source", systemImage: "trash")
            }
        }
    }
}

//#Preview {
//    SourceRow()
//}
