//
//  CollectionResequencingService.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/10/26.
//

import Foundation
import SwiftData

struct CollectionResequencingService {
    let context: ModelContext
    
    func resequenceSourcesAndSourceGroups(for mediaCollection: MediaCollection) throws {
        let mediaCollectionVM = CollectionEditView.ViewModel(collection: mediaCollection, modelContext: context)
        let groupedSortedSources = mediaCollectionVM.topLevelRows
        var sortOrder = 0
        for row in groupedSortedSources {
            switch row {
            case .group(let group):
                sortOrder += 1
                group.sortOrder = sortOrder

                // SwiftData relationship array ordering is not guaranteed.
                // Sort deterministically so resequencing is stable across saves.
                let groupedSources = group.sources.sorted { lhs, rhs in
                    if lhs.sortOrder != rhs.sortOrder {
                        return lhs.sortOrder < rhs.sortOrder
                    }
                    if lhs.primitiveName != rhs.primitiveName {
                        return lhs.primitiveName < rhs.primitiveName
                    }
                    return String(describing: lhs.persistentModelID) < String(describing: rhs.persistentModelID)
                }

                for source in groupedSources {
                    sortOrder += 1
                    source.sortOrder = sortOrder
                }
            case .groupedSource(let source):
                sortOrder += 1
                source.sortOrder = sortOrder
            case .ungroupedSource(let source):
                sortOrder += 1
                source.sortOrder = sortOrder
            }
        }
        
        try context.save()
    }
}
