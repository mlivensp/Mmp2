//
//  JsonDocument.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/29/26.
//

import Foundation
import SwiftUI
internal import UniformTypeIdentifiers

struct JsonDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    
    var content: String
    
    init(content: String) {
        self.content = content
    }
    
    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents,
           let json = String(data: data, encoding: .utf8) {
            self.content = json
        } else {
            throw CocoaError(.fileReadCorruptFile)
        }

    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = Data(content.utf8)
        return FileWrapper(regularFileWithContents: data)
    }
}
