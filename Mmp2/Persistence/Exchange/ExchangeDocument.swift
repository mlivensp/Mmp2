//
//  JsonDocument.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/29/26.
//

import Foundation
import SwiftUI
internal import UniformTypeIdentifiers

struct ExchangeDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    
    var content: Data
    
    init(content: Data) {
        self.content = content
    }
    
    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents {
            self.content = data
        } else {
            throw CocoaError(.fileReadCorruptFile)
        }

    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
//        let data = Data(content.utf8)
        return FileWrapper(regularFileWithContents: content)
    }
}
