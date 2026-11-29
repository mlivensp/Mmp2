//
//  CollectionEditViewModel.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 10/6/26.
//

import Foundation
import os
import SwiftData

extension CollectionEditView {
    @Observable
    final class ViewModel {
        let mediaCollection: MediaCollection
        let context: ModelContext
        
        internal var storedSources: [Source]
        internal var storedNameString: String
        internal var notes: String
        private var pendingSource: Source?
        private var pendingSourceRevision: UUID?
        
        internal var nameError: String?
        
        init(collection: MediaCollection, context: ModelContext) {
            self.mediaCollection = collection
            self.context = context
            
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
            
            rows.append(contentsOf:
                sources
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
            
            let repo = MediaCollectionRepository(context: context)
            do {
                let existingCollections = try repo.fetchAll()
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
        
        func validate() -> Bool {
            applyNameValidationResult(validateName(storedNameString))
            return isValid
        }
        
        func save() throws -> Bool {
            guard validate() else {
                throw AppError.attemptToSaveInvalidState("CollectionEditViewModel")
            }
            
            mediaCollection.primitiveName = storedNameString
            mediaCollection.name_normalized = storedNameString.normalizedForSearch
            mediaCollection.notes = notes.isEmpty ? nil : notes
            
            try context.save()
            return true
        }
        
        func delete(row: CollectionRow) -> CollectionRow? {
            guard let index = topLevelRows.firstIndex(of: row) else { return nil }
            switch row {
            case .group(_):
                return row
            case .groupedSource(let source):
                removeSource(source)
            case .ungroupedSource(let source):
                removeSource(source)
            }
            
            if storedSources.isEmpty {
                return nil
            }
            
            let newIndex = min(index, topLevelRows.count - 1)
            return topLevelRows[newIndex]
        }
        
        private func removeSource(_ source: Source) {
            if let index = storedSources.firstIndex(of: source) {
                storedSources.remove(at: index)
            }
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
