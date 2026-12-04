//
//  PersistentIdentifier+Extensions.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/28/26.
//

import Foundation
import SwiftData

extension PersistentIdentifier {
    var logValue: String {
        "\(self.id)"
    }
}
