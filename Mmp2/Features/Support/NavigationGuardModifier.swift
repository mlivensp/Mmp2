//
//  NavigationGuardModifier.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/13/26.
//

import Foundation
import SwiftUI

struct NavigationGuardModifier: ViewModifier {

    @Bindable var guardState: NavigationGuard

    func body(content: Content) -> some View {
        content
            .alert(
                "Discard Changes?",
                isPresented: $guardState.showDiscardConfirmation
            ) {
                Button("Stay and Correct", role: .cancel) {
                    guardState.cancelNavigation()
                }

                Button("Discard Changes", role: .destructive) {
                    guardState.discardAndNavigate()
                }
            } message: {
                Text(
                    "Your unsaved changes will be lost. Do you want to discard them?"
                )
            }
            .alert(
                "Save Failed",
                isPresented: Binding(
                    get: { guardState.saveError != nil },
                    set: {
                        if !$0 {
                            guardState.saveError = nil
                        }
                    }
                )
            ) {
                Button("OK") {
                    guardState.saveError = nil
                }
            } message: {
                Text(guardState.saveError ?? "")
            }
    }
}
