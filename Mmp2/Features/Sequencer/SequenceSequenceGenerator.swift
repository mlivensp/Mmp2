//
//  SequenceSequenceGenerator.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/12/26.
//

import Foundation

struct SequenceSequenceGenerator: SequenceGenerator {
    let sequences: [PlaybackSequence]
    
    func generateSequence() -> [TempoStep] {
        var result: [TempoStep] = []
        for sequence in sequences {
            if let timesToPlay = sequence.timesToPlay {
                for i in 0..<timesToPlay {
                    result.append(
                        TempoStep(
                            tempo: Float(sequence.value),
                            tempoIndex: i + 1,
                            tempoCount: timesToPlay,
                            sequenceIndex: 0,
                            sequenceOccurrence: 0,
                            repeatAsConstant: false))
                }
            } else {
                result.append(
                    TempoStep(
                        tempo: Float(sequence.value),
                        tempoIndex: 1,
                        tempoCount: 1,
                        sequenceIndex: 0,
                        sequenceOccurrence: 0,
                        repeatAsConstant: true))
            }
        }
        
        return result
    }
}
