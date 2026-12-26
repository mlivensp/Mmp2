//
//  PlaylistGroupEditViewModel.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/25/26.
//

import Foundation
import SwiftData
import os

extension PlaylistGroupEditView {
    @Observable
    final class ViewModel {
        let playlistGroup: PlaylistGroup
        let modelContext: ModelContext
        
        private var storedNameString: String
        var nameError: String?
        
        init(playlistGroup: PlaylistGroup, modelContext: ModelContext) {
            self.playlistGroup = playlistGroup
            self.modelContext = modelContext
            self.storedNameString = playlistGroup.primitiveName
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
            
            let searchName = nameValue.normalizedForSearch
            let excludedID = playlistGroup.persistentModelID
            let fetchDescriptor = FetchDescriptor<PlaylistGroup>(
                predicate: #Predicate {
                    $0.name_normalized == searchName
                    && $0.persistentModelID != excludedID
                })
            
            do {
                let existingPlaylistGroups = try modelContext.fetch(fetchDescriptor)
                if existingPlaylistGroups.isEmpty {
                    return .success(nameValue)
                } else {
                    return .failure("A playlist group with this name already exists.")
                }
            } catch {
                Log.persistence.error("PlaylistGroupEditViewModel.validateName error: \(error.localizedDescription)")
                return .failure("An error occured while editing the name. Please exit the application and try again.")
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
            let isDirty = storedNameString != playlistGroup.primitiveName
            return isDirty
        }
        
        func validate() -> Bool {
            applyNameValidationResult(validateName(storedNameString))
            return isValid
        }
        
        func save() {
            guard validate() else { return }
            playlistGroup.primitiveName = storedNameString
            playlistGroup.name_normalized = storedNameString.normalizedForSearch
        }
    }
}
