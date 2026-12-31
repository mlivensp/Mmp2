//
//  CollectionEditViewModel.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/6/26.
//

import Foundation
import os
import SwiftData
import UniformTypeIdentifiers

extension CollectionEditView {
    @MainActor
    @Observable
    final class ViewModel {
        let mediaCollection: MediaCollection
        let modelContext: ModelContext
        
        internal var storedSources: [Source]
        internal var storedNameString: String
        var notes: String
        private var pendingSource: Source?
        private var pendingSourceRevision: UUID?
        
        internal var nameError: String?
        
        init(collection: MediaCollection, modelContext: ModelContext) {
            self.mediaCollection = collection
            self.modelContext = modelContext
            
            self.storedNameString = collection.primitiveName
            self.notes = collection.notes ?? ""
            
            self.storedSources = mediaCollection.sources
        }
        
        var topLevelRows: [CollectionRow] {
            var rows: [CollectionRow] = []
            
            let groups = Set(
                sources.compactMap(\.sourceGroup)
            )
            
            rows.append(contentsOf: groups.map(CollectionRow.group))
            
            rows.append(
                contentsOf: sources
                .filter { $0.sourceGroup == nil }
                .map(CollectionRow.ungroupedSource)
            )
            
            return rows.sorted {
                $0.sortOrder < $1.sortOrder
            }
        }
        
        var sources: [Source] {
            storedSources.sorted(by: {
                if $0.effectiveSortOrder == $1.effectiveSortOrder {
                    return $0.sortOrder < $1.sortOrder
                } else {
                    return $0.sortOrder < $1.sortOrder
                }
            } )
        }
        
        func sources(in group: SourceGroup) -> [Source] {
            sources.filter { $0.sourceGroup == group }
                .sorted { $0.sortOrder < $1.sortOrder }
        }
        
        func beginAddingSource(_ source: Source, revision: UUID) {
            pendingSource = source
            pendingSourceRevision = revision
        }
        
        func finishAddingSource(revision: UUID) {
            guard let source = pendingSource, let previousRevision = pendingSourceRevision else {
                return
            }
            if revision != previousRevision && !storedSources.contains(source) {
                storedSources.append(source)
            }
            pendingSource = nil
            pendingSourceRevision = nil
        }
        
        func discardChanges() {
            storedNameString = mediaCollection.primitiveName
            notes = mediaCollection.notes ?? ""
            storedSources = mediaCollection.sources
        }
        
        var nameString: String {
            get { storedNameString }
            set {
                storedNameString = newValue
                applyNameValidationResult(validateName(storedNameString))
            }
        }
        
        // MARK: validation
        
        fileprivate func validateName(_ nameValue: String) -> ValidationResult<String> {
            if nameValue.trimmingCharacters(in: .whitespaces).isEmpty {
                return .failure("Name is required.")
            }
            
            let fetchDescriptor = FetchDescriptor<MediaCollection>()

            do {
                let existingCollections = try modelContext.fetch(fetchDescriptor)
                return validateNameUniqueness(nameValue, collection: mediaCollection, existingCollections: existingCollections)
            } catch {
                Log.persistence.error("MediaColledtionRepository.fetchAll \(error.localizedDescription)")
                return .failure("An error occured validating the name.")
            }
        }
        
        fileprivate func validateNameUniqueness(_ nameValue: String, collection: MediaCollection, existingCollections: [MediaCollection]) -> ValidationResult<String> {
            
            var collectionsToCheck: [MediaCollection]
            
            if collection.isNew {
                collectionsToCheck = existingCollections
            } else {
                collectionsToCheck = existingCollections.filter { $0.persistentModelID != collection.persistentModelID}
            }
            
            let sameNameCollectionss = collectionsToCheck.filter{ $0.primitiveName == nameValue }
            
            if sameNameCollectionss.isEmpty {
                return .success(nameValue)
            } else {
                return .failure("A collection with this name already exists.")
            }
        }
        
        // MARK: apply validation results
        
        private func applyNameValidationResult(_ result: ValidationResult<String>) {
            switch result {
            case .success:
                nameError = nil
            case .failure(let message):
                nameError = message
            }
        }
        
        var isValid: Bool {
            nameError == nil
        }
        
        var isDirty: Bool {
            let isDirty = storedNameString != mediaCollection.primitiveName
            || (notes.isEmpty ? mediaCollection.notes != nil : notes != mediaCollection.notes)
            || storedSources.count != mediaCollection.sources.count
//            || storedSources.contains { source in
//                !mediaCollection.sources.contains(where: { $0.persistentModelID == source.persistentModelID })
//            }
            return isDirty
        }
        
        func validate() -> Bool {
            applyNameValidationResult(validateName(storedNameString))
            return isValid
        }
        
        func save() throws {
            guard validate() else {
                throw AppError.attemptToSaveInvalidState("CollectionEditViewModel")
            }
            
            mediaCollection.primitiveName = storedNameString
            mediaCollection.name_normalized = storedNameString.normalizedForSearch
            mediaCollection.notes = notes.isEmpty ? nil : notes
            
            if (mediaCollection.isNew) {
                modelContext.insert(mediaCollection)
            }

//            for source in mediaCollection.sources where
//                !storedSources.contains(where: { $0.persistentModelID == source.persistentModelID }) {
//                modelContext.delete(source)
//            }
            for source in storedSources where
                !mediaCollection.sources.contains(where: { $0.persistentModelID == source.persistentModelID }) {
                mediaCollection.sources.append(source)
            }
            
            try modelContext.save()
            let resequencer = CollectionResequencingService(context: modelContext)
            try resequencer.resequenceSourcesAndSourceGroups(for: mediaCollection)
        }
        
//        func delete(row: CollectionRow) -> CollectionRow? {
//            guard let index = topLevelRows.firstIndex(of: row) else { return nil }
//            switch row {
//            case .group(let sourceGroup):
//                removeSourceGroup(sourceGroup)
//            case .groupedSource(let source):
//                removeSource(source)
//            case .ungroupedSource(let source):
//                removeSource(source)
//            }
//            
//            if storedSources.isEmpty {
//                return nil
//            }
//            
//            let newIndex = min(index, topLevelRows.count - 1)
//            return topLevelRows[newIndex]
//        }
        
        private func removeSourceGroup(_ sourceGroup: SourceGroup) {
            return // this is a NOP for now
        }
        
        func removeSource(_ source: Source) {
            if let index = storedSources.firstIndex(of: source) {
                storedSources.remove(at: index)
                modelContext.delete(source)
            }
        }
        
        // MARK: Add Sources In Folder
        func addSourcesInFolder(in url: URL) async throws {
            let didAccess = url.startAccessingSecurityScopedResource()
            
            defer {
                if didAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            
            let fileURLs = try getFiles(from: url)
            
            var sortOrder = mediaCollection.sources.map{ $0.sortOrder }.max() ?? 0
            sortOrder += 1
            
            for fileURL in fileURLs.sorted(by: { $0.path < $1.path }) {
                try await addSource(from: fileURL, sortOrder: sortOrder)
                sortOrder += 1
            }
        }
        
        private func getFiles(from url: URL) throws -> [URL] {
            let urls = try FileManager.default.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles]
            )

            return try urls.filter { fileURL in
                let values = try fileURL.resourceValues(forKeys: [.isRegularFileKey])
                return values.isRegularFile == true // && isLikelyMediaFile(fileURL)
            }
        }
//        
//        func isLikelyMediaFile(_ url: URL) -> Bool {
//            guard let type = UTType(filenameExtension: url.pathExtension) else {
//                return false
//            }
//
//            return type.conforms(to: .audio) ||
//                   type.conforms(to: .movie) ||
//                   type.conforms(to: .video)
//        }
        
        private func addSource(from url: URL, sortOrder: Int) async throws {
            Log.persistence.notice("Adding source from folder: \(url.path)")
            let didAccess = url.startAccessingSecurityScopedResource()
            
            defer {
                if didAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            
            guard let duration = await url.playableMediaDuration() else { return }
            
            let name = SourceNameBuilder.createSourceName(from: url.path)
            let bookmarkData = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            
            let playback = Playback.makeDraft(timesToPlay: 1)
            playback.playbackConstant = PlaybackConstant.makeDraft()
            let source = Source.makeDraft(name: name, sortOrder: sortOrder, path: url.path, bookmark: bookmarkData, duration: duration, pathIsValid: true, mediaCollection: mediaCollection, playback: playback)
            mediaCollection.sources.append(source)
            storedSources.append(source)
        }
        
        // MARK: Source list ordering
        
        func moveUp(_ selectedRow: CollectionRow) {
            let service = CollectionReorderingService()
            service.moveUp(selectedRow, topLevelRows: topLevelRows)
        }
        
        func moveDown(_ selectedRow: CollectionRow) {
            let service = CollectionReorderingService()
            service.moveDown(selectedRow, topLevelRows: topLevelRows)
        }
    }
}
