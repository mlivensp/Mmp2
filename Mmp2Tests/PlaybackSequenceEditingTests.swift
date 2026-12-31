import AppKit
import SwiftData
import SwiftUI
import Testing
@testable import Mmp

@MainActor
@Suite("Playback sequence editing")
struct PlaybackSequenceEditingTests {
    @Test("changing an existing value marks the view model dirty")
    func editedValueIsDirty() {
        let vm = PlaybackSequencesViewModel(sequences: [PlaybackSequence(playOrder: 1, value: 100)])
        #expect(!vm.isDirty)

        vm.sequenceVMs[0].valueString = "75"

        #expect(vm.isDirty)
    }

    @Test("typed text reaches the view model while still editing, and survives a view update")
    func typingIsCapturedImmediately() async throws {
        let vm = PlaybackSequencesViewModel.draft()
        _ = vm.addSequence()

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 400),
            styleMask: [.titled], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: PlaybackSequencesView(vm: vm, isBPM: false))
        window.makeKeyAndOrderFront(nil)
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(300))

        let table = try #require(findTable(in: window.contentView!))
        let field = try #require(table.view(atColumn: 1, row: 0, makeIfNecessary: true) as? NSTextField)
        #expect(window.makeFirstResponder(field))
        let editor = try #require(field.currentEditor() as? NSTextView)
        editor.selectAll(nil)
        editor.insertText("75", replacementRange: editor.selectedRange())

        #expect(vm.sequenceVMs[0].value == 75)

        try await Task.sleep(for: .milliseconds(300))
        #expect(field.currentEditor() != nil)
        #expect(field.stringValue == "75")
    }

    @Test("edited and added rows are saved by the playlist")
    func playlistSavePersistsSequenceValues() throws {
        let testContext = try TestModelContext()
        let context = testContext.context
        let collection = MediaCollection.makeDraft(name: "Collection")
        let source = Source.makeDraft(name: "Source", mediaCollection: collection, playback: Playback.makeDraft())
        context.insert(collection)
        context.insert(source)

        let item = PlaylistItem.makeDraft(source: source)
        let playlist = Playlist.makeDraft(name: "Playlist")
        context.insert(playlist)
        playlist.playlistItems.append(item)
        try context.save()

        // Add a custom sequence row
        let first = PlaylistEditView.ViewModel(playlist: playlist, context: context)
        let firstItem = try #require(first.playlistItems.first)
        firstItem.useCustomPlayback = true
        firstItem.playbackVM.mode = .sequence
        _ = firstItem.playbackVM.sequencesVM.addSequence()
        firstItem.playbackVM.sequencesVM.sequenceVMs[0].valueString = "75"
        #expect(first.isDirty)
        try first.save()
        #expect(item.playback?.playbackSequences?.map(\.value) == [75])

        // Edit that row
        let second = PlaylistEditView.ViewModel(playlist: playlist, context: context)
        #expect(!second.isDirty)
        let secondItem = try #require(second.playlistItems.first)
        secondItem.playbackVM.sequencesVM.sequenceVMs[0].valueString = "60"
        #expect(second.isDirty)
        try second.save()
        #expect(item.playback?.playbackSequences?.map(\.value) == [60])
    }

    @Test("item cancel undoes only the latest editing session")
    func itemCancelKeepsEarlierUnsavedChanges() throws {
        let testContext = try TestModelContext()
        let (_, vm) = try makePlaylist(in: testContext.context, itemCount: 1)
        let item = try #require(vm.playlistItems.first)

        item.beginEditing()
        item.useCustomPlayback = true
        item.playbackVM.mode = .sequence
        _ = item.playbackVM.sequencesVM.addSequence()
        item.playbackVM.sequencesVM.sequenceVMs[0].valueString = "75"

        item.beginEditing()
        item.secondsToDelayString = "9"
        item.playbackVM.sequencesVM.sequenceVMs[0].valueString = "60"
        _ = item.playbackVM.sequencesVM.addSequence()
        item.cancel()

        #expect(item.secondsToDelayString == "")
        #expect(item.useCustomPlayback)
        #expect(item.playbackVM.mode == .sequence)
        #expect(item.playbackVM.sequencesVM.sequenceVMs.map(\.value) == [75])
        try vm.save()
        #expect(item.playlistItem.playback?.playbackSequences?.map(\.value) == [75])
    }

    @Test("reordering, removing, notes and mode changes each count as unsaved")
    func playlistDetectsChanges() throws {
        let testContext = try TestModelContext()
        let context = testContext.context
        let (playlist, vm) = try makePlaylist(in: context, itemCount: 2)
        #expect(!vm.isDirty)

        vm.notes = "Warm up"
        #expect(vm.isDirty)
        try vm.save()
        #expect(!vm.isDirty)

        vm.moveItemDown(vm.playlistItems[0])
        #expect(vm.isDirty)
        try vm.save()
        #expect(!vm.isDirty)

        vm.playlistItems.removeLast()
        #expect(vm.isDirty)
        try vm.save()

        let item = try #require(vm.playlistItems.first)
        item.useCustomPlayback = true
        try vm.save()

        let reopened = PlaylistEditView.ViewModel(playlist: playlist, context: context)
        #expect(!reopened.isDirty)
        reopened.playlistItems[0].playbackVM.mode = .progression
        #expect(reopened.isDirty)
    }

    @Test("move arrows follow the displayed order")
    func moveArrowsFollowDisplayedOrder() throws {
        let testContext = try TestModelContext()
        let (_, vm) = try makePlaylist(in: testContext.context, itemCount: 3)
        let item = vm.playlistItems[0]
        #expect(!vm.canMoveUp(item))
        #expect(vm.canMoveDown(item))

        vm.moveItemDown(item)
        vm.moveItemDown(item)

        #expect(vm.canMoveUp(item))
        #expect(!vm.canMoveDown(item))
    }

    private func makePlaylist(
        in context: ModelContext,
        itemCount: Int
    ) throws -> (Playlist, PlaylistEditView.ViewModel) {
        let collection = MediaCollection.makeDraft(name: "Collection")
        context.insert(collection)
        let playlist = Playlist.makeDraft(name: "Playlist")
        context.insert(playlist)

        for order in 1...itemCount {
            let source = Source.makeDraft(name: "Source \(order)", mediaCollection: collection, playback: Playback.makeDraft())
            context.insert(source)
            playlist.playlistItems.append(PlaylistItem.makeDraft(playOrder: order, source: source))
        }
        try context.save()

        return (playlist, PlaylistEditView.ViewModel(playlist: playlist, context: context))
    }

    private func findTable(in view: NSView) -> NSTableView? {
        if let table = view as? NSTableView { return table }
        return view.subviews.lazy.compactMap { findTable(in: $0) }.first
    }
}
