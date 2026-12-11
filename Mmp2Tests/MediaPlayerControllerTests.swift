import Testing
import SwiftData
@testable import Mmp2

@MainActor
struct MediaPlayerControllerTests {
    @Test func adjustingPlayRateKeepsSelectedValue() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: SchemaV1.schema, configurations: config)
        let controller = MediaPlayerController(modelContext: ModelContext(container))

        for rate in [Float(0.73), 0, 1.25] {
            controller.playRate = rate
            #expect(controller.playRate == rate)
        }
        #expect(controller.displayRate == "125%")
    }

    @Test func constantRatePreservesSliderPrecisionWithBPM() {
        let sequencer = SequencerFactory.createConstantStepSequencer(value: 0.73, bpm: 72)

        #expect(sequencer.next() == 0.73)
        #expect(sequencer.next() == 0.73)
        #expect(sequencer.displayRate == "53 BPM")
    }
}
