//
//  MediaCollectionTreeExport.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/1/26.
//

import Foundation

struct MediaCollectionAggregateExchange: Codable {
    let mediaCollection: MediaCollectionExchange
    let sourceGroups: [SourceGroupExchange]?
    let sources: [SourceAggregateExchange]?
}
