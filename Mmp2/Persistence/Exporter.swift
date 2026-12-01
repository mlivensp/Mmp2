//
//  Exporter.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/29/26.
//

import Foundation
import SwiftData

struct Exporter {
    let context: ModelContext
    var indentLevel = 0
    
    init(context: ModelContext) {
        self.context = context
    }
    
    func export() throws -> String {
        var json: String
        
        json = try exportBlock(indentLevel) { indentLevel in
            try exportData(indentLevel)
        }
        
        return json
    }
    
    private func exportData(_ indentLevel: Int) throws -> String {
        var json: String
        
        json =  try exportVersion(indentLevel)
        json += ",\n"
        json += try exportSettings(indentLevel)
        json += ",\n"
        json += try exportMediaCollections(indentLevel)

        return json
    }
    
    private func exportVersion(_ indentLevel: Int) throws -> String {
        var json: String
        
        json = prefix(indentLevel) + exportLabelValue("os", value: "MacOS")
        json += try exportBlock(indentLevel, label: "version") { indentLevel in
            // TODO: get dbVersion
            prefix(indentLevel) + exportLabelValue("dbVersion", value: 0, addComma: false)
        }
        return json
    }
    
    private func exportSettings(_ indentLevel: Int) throws -> String {
        var json: String
        json = try exportBlock(indentLevel, label: "settings") { indentLevel in
            var json = ""
            json += prefix(indentLevel) + exportLabelValue("startupLocation", value: "Media")
            json += prefix(indentLevel) + exportLabelValue("theme", value: "system", addComma: false)
            return json
        }
        
        return json
    }
    
    private func exportMediaCollections(_ indentLevel: Int) throws -> String {
        let json: String
        
        let fetchDescriptor = FetchDescriptor<MediaCollection>(
            sortBy: [
                SortDescriptor(\.name_normalized),
                SortDescriptor(\.primitiveName)
            ]
        )
        
        let mediaCollections = try context.fetch(fetchDescriptor)
        json = try exportList(indentLevel, label: "mediaCollections") { indentLevel in
            var json = ""
            for mediaCollection in mediaCollections {
                json += try exportMediaCollectionBundle(indentLevel, mediaCollection)
            }
            
            return json
        }
        
        return json
    }
    
    private func exportMediaCollectionBundle(_ indentLevel: Int, _ mediaCollection: MediaCollection) throws -> String {
        var json = ""
        json += try exportBlock(indentLevel) { indentLevel in
            var json = ""
            json += try exportMediaCollection(indentLevel, mediaCollection)
            return json
        }
        return json
    }
    
    private func exportMediaCollection(_ indentLevel: Int, _ mediaCollection: MediaCollection) throws -> String {
        var json = ""
        
        json += try exportBlock(indentLevel, label: "collection") { indentLevel in
            var json = ""
            json += exportLabelValue("collectionId", value: mediaCollection.id.logValue)
            json += ",\n"
            json += exportLabelValue("name", value: mediaCollection.primitiveName)
            return json
        }
        return json
    }
    
    private func exportList(_ indentLevel: Int, label: String? = nil, output: (Int) throws -> String) throws -> String {
        var json: String = ""
        
        json += prefix(indentLevel)
        
        if let label {
            json += exportLabel(label) + ":"
        }
        
        json += prefix(indentLevel) + "[\n"
        json += try output(indentLevel + 1)
        json += "\n"
        json += prefix(indentLevel) + "]"
        
        return json
    }
    private func exportBlock(_ indentLevel: Int, label: String? = nil, output: (Int) throws -> String) throws -> String {
        var json: String = ""
        
        json += prefix(indentLevel)
        
        if let label {
            json += exportLabel(label) + ":"
        }
        
        json += prefix(indentLevel) + "{\n"
        json += try output(indentLevel + 1)
        json += "\n"
        json += prefix(indentLevel) + "}"
        
        return json
    }
    
    private func exportLabel(_ label: String) -> String {
        "\"\(label)\""
    }
    
    private func exportLabelValue(_ label: String, value: String, addComma: Bool = true) -> String {
        exportLabel(label) + ": \"\(value)\"" + (addComma ? "," : "") + "\n"
    }
    
    private func exportLabelValue(_ label: String, value: Int, addComma: Bool = true) -> String {
        exportLabel(label) + ": \(value)" + (addComma ? "," : "") + "\n"
    }
    
    private func prefix(_ indentLevel: Int) -> String {
        return String(repeating: "  ", count: indentLevel)
    }
}
