//
//  EditableTextField.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/13/26.
//

import AppKit

final class EditableTextField: NSTextField {

    var onChange: ((String) -> Void)?

    override func textDidChange(_ notification: Notification) {
        super.textDidChange(notification)

        onChange?(stringValue)
    }
}
