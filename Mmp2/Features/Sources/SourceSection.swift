//
//  SourceSection.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/13/26.
//

import SwiftUI

struct SourceSection: View {
    let wrapper: TopLevelSource
    let onSourceTapped: (Source) -> Void
    let onAddClip: (Source) -> Void
    let onSourceEdit: (Source) -> Void
    let onSourceDelete: (Source) -> Void
    let onClipTapped: (Clip) -> Void
    let onClipEdit: (Clip) -> Void
    let onClipDelete: (Clip) -> Void
    let appRootManager: AppRootManager
    
    var body: some View {
        let source = wrapper.source
        
        if source.clips.isEmpty {
            if source.clips.isEmpty {
                SourceRow(
                    source: source,
                    onAddClip: onAddClip,
                    onEdit: onSourceEdit,
                    onDelete: onSourceDelete
                )
                .onTapGesture { onSourceTapped(source) }
            }
            
        } else {
            DisclosureGroup(isExpanded: Binding(
                get: { wrapper.isExpanded },
                set: { wrapper.isExpanded = $0 }
            )) {
                ClipSection(
                    clips: source.clips,
                    source: source,
                    onClipTapped: onClipTapped,
                    onClipEdit: onClipEdit,
                    onClipDelete: onClipDelete,
                    appRootManager: appRootManager
                )
                .backgroundStyle(.pink)
            } label: {
                SourceRow(
                    source: source,
                    onAddClip: onAddClip,
                    onEdit: onSourceEdit,
                    onDelete: onSourceDelete
                )
                .onTapGesture { onSourceTapped(source) }
            }
        }
    }
}
