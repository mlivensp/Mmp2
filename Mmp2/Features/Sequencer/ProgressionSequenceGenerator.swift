//
//  StepwiseSequenceGenerator.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/5/26.
//

import Foundation

struct ProgressionSequenceGenerator: SequenceGenerator {
    let progression: PlaybackProgression
    
    func generateSequence() -> [TempoStep] {
        var sequence: [TempoStep] = []
        var tempo = progression.start
        let max = progression.max
        let step = progression.increment
        let timesToPlayEach = progression.timesToPlayEach

        guard timesToPlayEach > 0 else {
            return sequence
        }

        // Avoid an infinite loop when increment is not positive.
        guard step > 0 else {
            for i in 0..<timesToPlayEach {
                sequence.append(
                    TempoStep(
                        tempo: Float(tempo),
                        tempoIndex: i + 1,
                        tempoCount: timesToPlayEach,
                        sequenceIndex: 0,
                        sequenceOccurrence: 0,
                        repeatAsConstant: false))
            }
            return sequence
        }

        while true {
            for i in 0..<timesToPlayEach {
                sequence.append(
                    TempoStep(
                        tempo: Float(tempo),
                        tempoIndex: i + 1,
                        tempoCount: timesToPlayEach,
                        sequenceIndex: 0,
                        sequenceOccurrence: 0,
                        repeatAsConstant: false))
            }

            if tempo >= max {
                break
            }

            tempo = min(tempo + step, max)
        }
        
        return sequence
    }
}
