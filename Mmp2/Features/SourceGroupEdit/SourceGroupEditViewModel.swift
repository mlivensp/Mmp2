//
//  SourceGroupEditViewModel.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/25/26.
//

import Foundation
import SwiftData

extension SourceGroupEditView {
    @Observable
    final class ViewModel {
        let sourceGroup: SourceGroup
        let sourceGroups: [SourceGroup]
        
        private var storedNameString: String
        var nameError: String?
        
        init(sourceGroup: SourceGroup, sourceGroups: [SourceGroup]) {
            self.sourceGroup = sourceGroup
            self.sourceGroups = sourceGroups
            self.storedNameString = sourceGroup.primitiveName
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
            
            if let existingSourceGroup = sourceGroups.first( where: { $0.primitiveName == nameValue } ) {
                if existingSourceGroup.persistentModelID == sourceGroup.persistentModelID {
                    return .success(nameValue)
                } else {
                    return .failure("A source group with this name already exists.")
                }
            } else {
                return .success(nameValue)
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
            let isDirty = storedNameString != sourceGroup.primitiveName
            return isDirty
        }
        
        func validate() -> Bool {
            applyNameValidationResult(validateName(storedNameString))
            return isValid
        }
        
        func save() {
            guard validate() else { return }
            sourceGroup.primitiveName = storedNameString
            sourceGroup.name_normalized = storedNameString.normalizedForSearch
        }
    }
}
