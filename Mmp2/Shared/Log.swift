//
//  Log.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/28/26.
//

import Foundation
import OSLog

import OSLog

enum Log {
    private static let subsystem =
        Bundle.main.bundleIdentifier ?? "UnknownBundle"

    static let ui          = Logger(subsystem: subsystem, category: "UI")
    static let playback    = Logger(subsystem: subsystem, category: "Playback")
    static let media       = Logger(subsystem: subsystem, category: "Media")
    static let filesystem  = Logger(subsystem: subsystem, category: "Filesystem")
    static let persistence = Logger(subsystem: subsystem, category: "Persistence")
}
