//
//  GroupSection.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/13/26.
//

import SwiftUI

struct GroupSection: View {
    let wrapper: TopLevelSourceGroup
    let onSourceTapped: (Source) -> Void
    let onAddClip: (Source) -> Void
    let onSourceEdit: (Source) -> Void
    let onSourceDelete: (Source) -> Void
    let onClipTapped: (Clip) -> Void
    let onClipEdit: (Clip) -> Void
    let onClipDelete: (Clip) -> Void
    let appRootManager: AppRootManager
    
    var body: some View {
        let _ = print(
               "GroupSection body:",
               wrapper.sourceGroup.primitiveName,
               "sources:",
               wrapper.sources.map(\.source.primitiveName)
           )
        DisclosureGroup(isExpanded: Binding(
            get: { wrapper.isExpanded },
            set: { wrapper.isExpanded = $0 }
        )) {
            ForEach(wrapper.sources) { sourceWrapper in
                SourceSection(
                    wrapper: sourceWrapper,
                    onSourceTapped: onSourceTapped,
                    onAddClip: onAddClip,
                    onSourceEdit: onSourceEdit,
                    onSourceDelete: onSourceDelete,
                    onClipTapped: onClipTapped,
                    onClipEdit: onClipEdit,
                    onClipDelete: onClipDelete,
                    appRootManager: appRootManager
                )
            }
        } label: {
            Label(wrapper.sourceGroup.primitiveName,
                  systemImage: "rectangle.stack")
//                  systemImage: "music.note.square.stack")
        }
    }
}
