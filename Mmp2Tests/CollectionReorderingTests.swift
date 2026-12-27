//
//  CollectionReorderingTests.swift
//  Mmp2Tests
//
//  Created by Michael Livenspargar on 11/7/26.
//

@testable import Mmp
import Foundation
import Testing
import SwiftData

@MainActor
@Suite("Collection editor source additions")
struct CollectionEditorSourceAdditionTests {
    @Test("saved new sources appear in the collection editor", arguments: [false, true])
    func savedNewSourceAppears(grouped: Bool) throws {
        let context = try TestModelContext().context
        let collection = MediaCollection(name: "Collection")
        let group = SourceGroup(name: "Group", sortOrder: 1)
        collection.sourceGroups.append(group)
        let existing = Source.makeDraft(name: "Existing", sortOrder: 1, mediaCollection: collection)
        context.insert(collection)
        context.insert(group)
        context.insert(existing)
        try context.save()

        let vm = CollectionEditView.ViewModel(collection: collection, modelContext: context)
        _ = vm.delete(row: .ungroupedSource(existing))
        vm.nameString = "Edited collection"
        let source = Source.makeDraft(name: "New source", sortOrder: 2, mediaCollection: collection)
        let revision = UUID()
        vm.beginAddingSource(source, revision: revision)
        let sourceVM = SourceEditView.ViewModel(source: source, collection: collection, context: context)
        if grouped {
            sourceVM.sourceGroup = group
        }
        try sourceVM.save()

        let savedRevision = UUID()
        vm.finishAddingSource(revision: savedRevision)
        vm.finishAddingSource(revision: savedRevision)

        #expect(vm.nameString == "Edited collection")
        #expect(vm.sources == [source])
        if grouped {
            #expect(vm.topLevelRows == [.group(group)])
            #expect(vm.sources(in: group) == [source])
        } else {
            #expect(vm.topLevelRows == [.ungroupedSource(source)])
        }
    }

    @Test("cancelled new sources do not appear in the collection editor")
    func cancelledNewSourceDoesNotAppear() throws {
        let context = try TestModelContext().context
        let collection = MediaCollection(name: "Collection")
        context.insert(collection)
        try context.save()
        let vm = CollectionEditView.ViewModel(collection: collection, modelContext: context)
        let source = Source.makeDraft(name: "Cancelled", mediaCollection: collection)
        let revision = UUID()
        vm.beginAddingSource(source, revision: revision)

        vm.finishAddingSource(revision: revision)
        vm.finishAddingSource(revision: UUID())

        #expect(vm.sources.isEmpty)
        #expect(vm.topLevelRows.isEmpty)
    }
}

@MainActor
@Suite("Collection Reordering")
struct CollectionReorderingTests {
    @Test
    func moveGroupUp() {
        let mediaCollection = MediaCollection.makeDraft()
        let groupA = makeGroup(
            name: "A",
            sortOrder: 1
        )

        let groupB = makeGroup(
            name: "B",
            sortOrder: 2
        )

        mediaCollection.sourceGroups.append(contentsOf: [groupA, groupB])
        let rows: [CollectionRow] = [
            .group(groupA),
            .group(groupB)
        ]

        let service = CollectionReorderingService()

        service.moveUp(.group(groupB), topLevelRows: rows)

        #expect(groupA.sortOrder == 2)
        #expect(groupB.sortOrder == 1)
    }

    @Test
    func firstGroupCannotMoveUp() async throws {
        let mediaCollection = MediaCollection.makeDraft()

        let groupA = makeGroup(
            name: "A",
            sortOrder: 1
        )

        mediaCollection.sourceGroups.append(groupA)
        let rows: [CollectionRow] = [
            .group(groupA)
        ]
        
        let service = CollectionReorderingService()
        service.moveUp(.group(groupA), topLevelRows: rows)

        #expect(groupA.sortOrder == 1)
    }
    
    @Test
    func lastGroupCannotMoveDown() async throws {
        let mediaCollection = MediaCollection.makeDraft()

        let groupA = makeGroup(
            name: "A",
            sortOrder: 1
        )

        mediaCollection.sourceGroups.append(groupA)
        let rows: [CollectionRow] = [
            .group(groupA)
        ]
        
        let service = CollectionReorderingService()

        service.moveDown(.group(groupA), topLevelRows: rows)

        #expect(groupA.sortOrder == 1)
    }
    
    @Test
    func ungroupedSourceMovesAboveGroup() async throws {
        let mediaCollection = MediaCollection.makeDraft()

        let group = makeGroup(
            name: "Group",
            sortOrder: 1
        )

        mediaCollection.sourceGroups.append(group)
        let source = makeSource(
            name: "Source",
            sortOrder: 2,
            mediaCollection: mediaCollection
        )

 
        let rows: [CollectionRow] = [
            .group(group),
            .ungroupedSource(source)
        ]
        
        let service = CollectionReorderingService()

        service.moveUp(.ungroupedSource(source), topLevelRows: rows)

        #expect(source.sortOrder == 1)
        #expect(group.sortOrder == 2)
    }
    
    @Test
    func ungroupedSourceMovesBelowGroup() async throws {
        let mediaCollection = MediaCollection.makeDraft()

        let source = makeSource(
            name: "Source",
            sortOrder: 1,
            mediaCollection: mediaCollection
        )

        let group = makeGroup(
            name: "Group",
            sortOrder: 2
        )

        mediaCollection.sourceGroups.append(group)
        let rows: [CollectionRow] = [
            .ungroupedSource(source),
            .group(group)
        ]
        
        let service = CollectionReorderingService()

        service.moveDown(.ungroupedSource(source), topLevelRows: rows)

        #expect(source.sortOrder == 2)
        #expect(group.sortOrder == 1)
    }
    
    @Test
    func groupedSourceMovesUpWithinGroup() async throws {
        let mediaCollection = MediaCollection.makeDraft()

        let group = makeGroup(
            name: "Group",
            sortOrder: 1
        )

        mediaCollection.sourceGroups.append(group)
        let source1 = makeSource(
            name: "1",
            sortOrder: 1,
            mediaCollection: mediaCollection,
            group: group
        )

        let source2 = makeSource(
            name: "2",
            sortOrder: 2,
            mediaCollection: mediaCollection,
            group: group
        )

        group.sources.append(contentsOf: [source1, source2])

        let rows: [CollectionRow] = [
            .group(group)
        ]
        
        let service = CollectionReorderingService()

        service.moveUp(.groupedSource(source2), topLevelRows: rows)

        #expect(group.sources.count == 2)
        #expect(source2.sortOrder == 1)
        #expect(source1.sortOrder == 2)
    }
    
    @Test
    func firstGroupedSourceCannotMoveUp() async throws {
        let mediaCollection = MediaCollection.makeDraft()

        let group = makeGroup(
            name: "Group",
            sortOrder: 1
        )

        mediaCollection.sourceGroups.append(group)
        let source = makeSource(
            name: "1",
            sortOrder: 1,
            mediaCollection: mediaCollection,
            group: group
        )

        group.sources.append(source)

        let rows: [CollectionRow] = [
            .group(group)
        ]
        
        let service = CollectionReorderingService()

        service.moveUp(.groupedSource(source), topLevelRows: rows)

        #expect(source.sortOrder == 1)
    }
    
    @Test
    func lastGroupedSourceCannotMoveDown() async throws {
        let mediaCollection = MediaCollection.makeDraft()

        let group = makeGroup(
            name: "Group",
            sortOrder: 1
        )

        mediaCollection.sourceGroups.append(group)
        let source = makeSource(
            name: "1",
            sortOrder: 1,
            mediaCollection: mediaCollection,
            group: group
        )

        group.sources.append(source)

        let rows: [CollectionRow] = [
            .group(group)
        ]
        
        let service = CollectionReorderingService()

        service.moveDown(.groupedSource(source), topLevelRows: rows)

        #expect(source.sortOrder == 1)
    }
    
    @Test
    func movingGroupedSourceDoesNotAffectGroupOrder() async throws {
        let mediaCollection = MediaCollection.makeDraft()

        let groupA = makeGroup(
            name: "A",
            sortOrder: 1
        )

        let groupB = makeGroup(
            name: "B",
            sortOrder: 2
        )

        mediaCollection.sourceGroups.append(contentsOf: [groupA, groupB])
        let source1 = makeSource(
            name: "1",
            sortOrder: 1,
            mediaCollection: mediaCollection,
            group: groupA
        )

        let source2 = makeSource(
            name: "2",
            sortOrder: 2,
            mediaCollection: mediaCollection,
            group: groupA
        )
        
        groupA.sources.append(contentsOf: [source1, source2])

        let rows: [CollectionRow] = [
            .group(groupA),
            .group(groupB)
        ]
        
        let service = CollectionReorderingService()

        service.moveUp(.groupedSource(source2), topLevelRows: rows)

        #expect (groupA.sources.count == 2)
        #expect(groupA.sortOrder == 1)
        #expect(groupB.sortOrder == 2)
    }
    
    @Test
    func moveGroupDownPastUngroupedSource() {
        let mediaCollection = MediaCollection.makeDraft()

        let group = makeGroup(
            name: "Group A",
            sortOrder: 1
        )
        
        mediaCollection.sourceGroups.append(group)

        let source = makeSource(
            name: "Source A",
            sortOrder: 2,
            mediaCollection: mediaCollection
        )

        let rows: [CollectionRow] = [
            .group(group),
            .ungroupedSource(source)
        ]

        let service = CollectionReorderingService()

        service.moveDown(
            .group(group),
            topLevelRows: rows
        )

        #expect(group.sortOrder == 2)
        #expect(source.sortOrder == 1)
    }
    
    @Test
    func repeatedMoveUpProducesExpectedOrdering() async throws {
        let mediaCollection = MediaCollection.makeDraft()
        let group1 = makeGroup(name: "GroupA", sortOrder: 1)
        let group2 = makeGroup(name: "GroupB", sortOrder: 2)
        let group3 = makeGroup(name: "GroupC", sortOrder: 3,)

        mediaCollection.sourceGroups.append(contentsOf: [group1, group2, group3])
        let rows: [CollectionRow] = [
            .group(group1),
            .group(group2),
            .group(group3)
        ]
        
        let service = CollectionReorderingService()

        service.moveUp(.group(group3), topLevelRows: rows)
        service.moveUp(.group(group3), topLevelRows: rows)

        #expect(group3.sortOrder == 1)
    }

    @Test
    func resequencingGroupedSourcesIsDeterministic() throws {
        let context = try TestModelContext().context
        let collection = MediaCollection(name: "Collection")
        let group = SourceGroup(name: "Group", sortOrder: 1)
        collection.sourceGroups.append(group)

        let source = Source.makeDraft(name: "Source", sortOrder: 1, mediaCollection: collection, sourceGroup: group)
        let otherSource = Source.makeDraft(name: "Other", sortOrder: 2, mediaCollection: collection, sourceGroup: group)
        collection.sources.append(contentsOf: [source, otherSource])

        context.insert(collection)
        context.insert(source)
        context.insert(otherSource)
        try context.save()

        // Force a relationship order that disagrees with source sortOrder.
        group.sources = [otherSource, source]
        try context.save()

        let resequencer = CollectionResequencingService(context: context)
        try resequencer.resequenceSourcesAndSourceGroups(for: collection)

        #expect(group.sortOrder == 1)
        #expect(source.sortOrder == 2)
        #expect(otherSource.sortOrder == 3)
    }
    
    // MARK: Helpers
    
    private func makeGroup(
        name: String,
        sortOrder: Int) -> SourceGroup {

        SourceGroup(
            name: name,
            sortOrder: sortOrder
        )
    }

    private func makeSource(
        name: String,
        sortOrder: Int,
        mediaCollection: MediaCollection,
        group: SourceGroup? = nil
    ) -> Source {
        return Source.makeDraft(name: name, sortOrder: sortOrder, mediaCollection: mediaCollection, sourceGroup: group)
    }
    
    private func makeViewModel(
        groups: [SourceGroup] = [],
        sources: [Source] = []
    ) throws -> CollectionEditView.ViewModel {

        let container = try ModelContainer(
            for:
                MediaCollection.self,
                Source.self,
                SourceGroup.self,
                Playback.self,
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true
            )
        )

        let context = container.mainContext

        let collection = MediaCollection.makeDraft(
            name: "Test Collection"
        )

        context.insert(collection)

        for group in groups {
            context.insert(group)

            if !collection.sourceGroups.contains(group) {
                collection.sourceGroups.append(group)
            }
        }
        
        for source in sources {
            context.insert(source)

            if !collection.sources.contains(source) {
                collection.sources.append(source)
            }
        }

        return CollectionEditView.ViewModel(
            collection: collection,
            modelContext: context
        )
    }}
