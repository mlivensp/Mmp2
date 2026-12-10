//
//  ErrorFieldModifier.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 9/28/26.
//

import Foundation
import SwiftUI

struct ErrorFieldModifier: ViewModifier {
    let hasError: Bool

    func body(content: Content) -> some View {
        content
    }
}

extension View {
    func errorField(_ hasError: Bool) -> some View {
        self.modifier(ErrorFieldModifier(hasError: hasError))
    }
}
