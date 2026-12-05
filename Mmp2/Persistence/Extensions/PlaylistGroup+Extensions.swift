//
//  PlaylistGroup+Extensions.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/3/26.
//

import Foundation

extension PlaylistGroup {
    static func makeDraft(name: String = "", isExpanded: Bool = false) -> PlaylistGroup {
        PlaylistGroup(name: name, isExpanded: isExpanded)
    }
}
