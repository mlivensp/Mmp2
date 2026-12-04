//
//  Settings+Extensions.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/2/26.
//

import Foundation

extension Settings {
    static func makeDraft(startupLocation: String = "", theme: String = "system") -> Settings {
        Settings(startupLocation: startupLocation, theme: theme)
    }
}
