//
//  NavigationGuard.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/13/26.
//

import SwiftUI
import os

@MainActor
@Observable
final class NavigationGuard {

    var showDiscardConfirmation = false
    var saveError: String?

    @ObservationIgnored
    private var pendingNavigation: (() -> Void)?

    func requestNavigation(
        isDirty: Bool,
        isValid: Bool,
        save: () throws -> Void,
        discard: @escaping () -> Void,
        navigate: @escaping () -> Void
    ) {
        // Nothing to save.
        guard isDirty else {
            navigate()
            return
        }

        // Invalid changes require confirmation.
        guard isValid else {
            pendingNavigation = {
                discard()
                navigate()
            }

            showDiscardConfirmation = true
            return
        }

        // Valid changes are saved automatically.
        do {
            try save()
            navigate()
        } catch {
            saveError = error.localizedDescription
            Log.persistence.error("\(self.saveError!)")
        }
    }
    
    func requestCancel(
        isDirty: Bool,
        discard: @escaping () -> Void,
        navigate: @escaping () -> Void
    ) {
        guard isDirty else {
            navigate()
            return
        }

        pendingNavigation = {
            discard()
            navigate()
        }

        showDiscardConfirmation = true
    }
    
    func discardAndNavigate() {
        let action = pendingNavigation
        pendingNavigation = nil
        action?()
    }

    func cancelNavigation() {
        pendingNavigation = nil
    }
}
