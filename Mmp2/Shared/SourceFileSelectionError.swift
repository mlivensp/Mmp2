//
//  SourceFileSelectionError.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/28/26.
//

import Foundation

enum SourceFileSelectionError : LocalizedError {
    case accessDenied
    case notPlayable
    
    var errorDescription: String? {
        switch self {
        case .accessDenied:
            return "Unable to access the selected file."

        case .notPlayable:
            return "The selected file cannot be played by AVPlayer."
        }
    }
}
