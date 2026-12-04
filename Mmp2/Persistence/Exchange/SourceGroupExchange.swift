//
//  SourceGroupExport.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct SourceGroupExchange: Codable {
    let id: UUID
    let name: String
    let sortOrder: Int
    let isExpanded: Bool
}
