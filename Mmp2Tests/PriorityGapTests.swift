import Foundation
import SwiftData
import Testing
@testable import Mmp

@MainActor
@Suite("Playlist validation")
struct PlaylistValidationTests {
    @Test("default delay rejects negative values")
    func defaultDelayRejectsNegativeValues() throws {
        let context = try TestModelContext().context
        let playlist = Playlist.makeDraft(name: "Playlist")
        let vm = PlaylistEditView.ViewModel(playlist: playlist, context: context)

        vm.defaultDelayString = "-1"

        #expect(vm.defaultDelayError == "The value must be a number 0 or greater.")
        #expect(!vm.isValid)
        #expect(throws: AppError.attemptToSaveInvalidState("PlaylistEditViewModel")) {
            try vm.save()
        }
    }

    @Test("times to repeat accepts empty and positive values only")
    func timesToRepeatValidation() throws {
        let context = try TestModelContext().context
        let playlist = Playlist.makeDraft(name: "Playlist")
        let vm = PlaylistEditView.ViewModel(playlist: playlist, context: context)

        vm.timesToRepeatString = "0"
        #expect(vm.timesToRepeatError == "The value must be empty or a number greater than 0.")
        #expect(!vm.isValid)

        vm.timesToRepeatString = "-2"
        #expect(!vm.isValid)

        vm.timesToRepeatString = ""
        #expect(vm.timesToRepeatError == nil)
        #expect(vm.isValid)

        vm.timesToRepeatString = "3"
        #expect(vm.timesToRepeatError == nil)
        #expect(vm.isValid)
    }

    @Test("playlist item delay rejects negative values")
    func itemDelayRejectsNegativeValues() throws {
        let context = try TestModelContext().context
        let collection = MediaCollection.makeDraft(name: "Collection")
        let playback = Playback.makeDraft()
        let source = Source.makeDraft(name: "Source", mediaCollection: collection, playback: playback)
        collection.sources.append(source)
        context.insert(collection)
        context.insert(playback)
        context.insert(source)

        let item = PlaylistItem.makeDraft(source: source)
        let vm = try PlaylistItemViewModel(playlistItem: item, context: context)

        vm.secondsToDelayString = "-1"

        #expect(vm.secondsToDelayError == "The value must be a number 0 or greater.")
        #expect(!vm.isValid)
    }
}

@MainActor
@Suite("Collection reconciliation")
struct CollectionReconciliationTests {
    @Test("removing a source marks collection dirty and deletes it on save")
    func removeSourcePersists() throws {
        let context = try TestModelContext().context
        let collection = MediaCollection.makeDraft(name: "Collection")
        let source = Source.makeDraft(name: "Source", mediaCollection: collection)
        collection.sources.append(source)
        context.insert(collection)
        context.insert(source)
        try context.save()

        let vm = CollectionEditView.ViewModel(collection: collection, context: context)
        _ = vm.delete(row: .ungroupedSource(source))

        #expect(vm.isDirty)
        try vm.save()

        let remaining = try context.fetch(FetchDescriptor<Source>())
        #expect(remaining.isEmpty)
    }

    @Test("discard restores collection name and source list")
    func discardRestoresCollection() throws {
        let context = try TestModelContext().context
        let collection = MediaCollection.makeDraft(name: "Original")
        let source = Source.makeDraft(name: "Source", mediaCollection: collection)
        collection.sources.append(source)
        context.insert(collection)
        context.insert(source)
        try context.save()

        let vm = CollectionEditView.ViewModel(collection: collection, context: context)
        vm.nameString = "Changed"
        _ = vm.delete(row: .ungroupedSource(source))

        vm.discardChanges()

        #expect(vm.nameString == "Original")
        #expect(vm.sources == [source])
        #expect(!vm.isDirty)
    }
}

@MainActor
@Suite("Import and export")
struct ImportExportPriorityTests {
    @Test("export then import round trips core catalog data")
    func exportImportRoundTrip() throws {
        let sourceContext = try TestModelContext().context
        let collection = MediaCollection.makeDraft(name: "Collection")
        let sourcePlayback = Playback.makeDraft(timesToPlay: 1)
        sourcePlayback.playbackConstant = PlaybackConstant.makeDraft()
        let source = Source.makeDraft(
            name: "Source",
            bpm: 120,
            duration: 42,
            mediaCollection: collection,
            playback: sourcePlayback
        )
        collection.sources.append(source)
        source.clips.append(Clip.makeDraft(
            name: "Clip",
            startSeconds: 1,
            endSeconds: 5,
            source: source
        ))
        let playlist = Playlist.makeDraft(name: "Playlist", timesToPlay: 2)

        sourceContext.insert(collection)
        sourceContext.insert(sourcePlayback)
        sourceContext.insert(source)
        sourceContext.insert(playlist)
        try sourceContext.save()

        let data = try Exporter(context: sourceContext).export()

        let targetContext = try TestModelContext().context
        try ImportService(context: targetContext).importFile(from: data)

        let collections = try targetContext.fetch(FetchDescriptor<MediaCollection>())
        let sources = try targetContext.fetch(FetchDescriptor<Source>())
        let clips = try targetContext.fetch(FetchDescriptor<Clip>())
        let playlists = try targetContext.fetch(FetchDescriptor<Playlist>())

        #expect(collections.count == 1)
        #expect(collections.first?.primitiveName == "Collection")
        #expect(sources.count == 1)
        #expect(sources.first?.primitiveName == "Source")
        #expect(sources.first?.bpm == 120)
        #expect(clips.count == 1)
        #expect(clips.first?.primitiveName == "Clip")
        #expect(playlists.count == 1)
        #expect(playlists.first?.primitiveName == "Playlist")
        #expect(playlists.first?.timesToPlay == 2)
    }

    @Test("malformed import data throws")
    func malformedImportThrows() throws {
        let context = try TestModelContext().context
        let data = Data("{not json".utf8)

        #expect(throws: Error.self) {
            try ImportService(context: context).importFile(from: data)
        }
    }

    @Test("unsupported import version throws")
    func unsupportedImportVersionThrows() throws {
        let context = try TestModelContext().context
        let data = Data(#"{"version":{"major":999,"minor":0}}"#.utf8)

        #expect(throws: AppError.unknownImportVersion("999.0")) {
            try ImportService(context: context).importFile(from: data)
        }
    }
}

@MainActor
@Suite("Navigation guard")
struct NavigationGuardPriorityTests {
    @Test("dirty invalid navigation requires discard confirmation")
    func invalidNavigationRequiresConfirmation() {
        let guardState = NavigationGuard()
        var navigated = false
        var discarded = false

        guardState.requestNavigation(
            isDirty: true,
            isValid: false,
            save: {},
            discard: { discarded = true },
            navigate: { navigated = true }
        )

        #expect(guardState.showDiscardConfirmation)
        #expect(!navigated)
        guardState.discardAndNavigate()
        #expect(discarded)
        #expect(navigated)
        #expect(!guardState.showDiscardConfirmation)
    }

    @Test("save failure leaves navigation at current view")
    func saveFailureDoesNotNavigate() {
        let guardState = NavigationGuard()
        var navigated = false

        guardState.requestNavigation(
            isDirty: true,
            isValid: true,
            save: { throw AppError.invalidState },
            discard: {},
            navigate: { navigated = true }
        )

        #expect(!navigated)
        #expect(guardState.saveError != nil)
    }
}
