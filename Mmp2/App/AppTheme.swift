//
//  AppTheme.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/30/26.
//

import Foundation
import SwiftData
import SwiftUI

enum AppTheme: String, CaseIterable {
    case system
    case light
    case dark
}

extension AppTheme {
    static func getColorScheme(context: ModelContext) -> ColorScheme? {
        let fetchDescriptor = FetchDescriptor<Settings>()
        let settingsValues = try? context.fetch(fetchDescriptor)
        
        if let settings = settingsValues?.first {
            switch settings.theme {
            case "light":
                return .light
            case "dark":
                return .dark
            default:
                return nil
            }
        }
        
        return nil
    }
}
