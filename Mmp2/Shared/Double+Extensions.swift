//
//  Double+Extensions.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/6/26.
//

import Foundation

extension Double {
    func roundedTo1Place() -> Double {
        (self * 10).rounded() / 10
    }
    func roundedTo2Places() -> Double {
        (self * 100).rounded() / 100
    }
    
    /// Interprets the value as a TimeInterval and formats it as:
    /// h:mm:ss.ff
    /// m:ss.ff
    /// s.ff
    var timeIntervalString: String {
        let totalHundredths = Int((self * 100).rounded())
        
        let hours = totalHundredths / 360_000
        let minutes = (totalHundredths % 360_000) / 6_000
        let seconds = (totalHundredths % 6_000) / 100
        let hundredths = totalHundredths % 100
        
        if hours > 0 {
            return String(
                format: "%d:%02d:%02d.%02d",
                hours, minutes, seconds, hundredths
            )
        }
        
        if minutes > 0 {
            return String(
                format: "%d:%02d.%02d",
                minutes, seconds, hundredths
            )
        }
        
        return String(
            format: "%d.%02d",
            seconds, hundredths
        )
    }
}
