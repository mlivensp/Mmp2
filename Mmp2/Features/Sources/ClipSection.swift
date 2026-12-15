//
//  ClipSection.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/13/26.
//

import os
import SwiftUI

struct ClipSection: View {
    let clips: [Clip]
    let source: Source
    let onClipTapped: (Clip) -> Void
    let onClipEdit: (Clip) -> Void
    let onClipDelete: (Clip) -> Void
    let appRootManager: AppRootManager
    
    var body: some View {
        let sortedClips = clips.sorted(by: {
            if $0.startSeconds == $1.startSeconds {
                return $0.endSeconds < $1.endSeconds
            } else {
                return $0.startSeconds < $1.startSeconds
            }
        })
        
        let _ = dumpClips(sortedClips)
        
        Group {
            ForEach(sortedClips) { clip in
                ClipRow(
                    clip: clip,
                    onClipEdit: onClipEdit,
                    onClipDelete: onClipDelete
                    )
                .onTapGesture { onClipTapped(clip) }
            }
        }
        .backgroundStyle(.orange)
    }
    
    func dumpClips(_ clips: [Clip]) {
        for clip in clips {
            Log.persistence.info("\(clip.primitiveName) \(clip.startSeconds) \(clip.endSeconds)")
        }
    }
}
