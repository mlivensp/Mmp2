@testable import Mmp2
import SwiftUI
import Testing

@MainActor
@Suite("Home navigation", .serialized)
struct HomeNavigationTests {
    @Test
    func collectionSourcesAndEditorsUseTheDetailStack() {
        let manager = AppRootManager.shared
        let originalCategory = manager.selectedCategory
        let originalPath = manager.detailPath
        let originalRoot = manager.currentRoot
        let originalSource = manager.selectedSource
        let originalClip = manager.selectedClip
        defer {
            manager.selectedCategory = originalCategory
            manager.detailPath = originalPath
            manager.currentRoot = originalRoot
            manager.selectedSource = originalSource
            manager.selectedClip = originalClip
        }

        manager.selectedCategory = .collections
        manager.detailPath = NavigationPath()
        let collection = MediaCollection.makeDraft(name: "Collection")
        let source = Source.makeDraft(name: "Source", mediaCollection: collection)
        manager.detailPath.append(DetailRoute.sources(collection))
        let sourcesPath = manager.detailPath
        #expect(sourcesPath.count == 1)

        manager.editSource(source, in: collection)
        #expect(manager.detailPath.count == 2)
        manager.detailPath.removeLast()
        #expect(manager.detailPath == sourcesPath)

        manager.play(source: source)
        manager.currentRoot = .home
        #expect(manager.detailPath == sourcesPath)

        manager.detailPath.removeLast()
        #expect(manager.detailPath.isEmpty)
        manager.editCollection(collection)
        #expect(manager.detailPath.count == 1)
        manager.detailPath.removeLast()
        #expect(manager.detailPath.isEmpty)
    }

    @Test
    func categoryChangesClearEditorPathButReselectingDoesNot() {
        let manager = AppRootManager.shared
        let originalCategory = manager.selectedCategory
        let originalPath = manager.detailPath
        defer {
            manager.selectedCategory = originalCategory
            manager.detailPath = originalPath
        }

        manager.selectedCategory = .collections
        manager.editCollection(MediaCollection.makeDraft())
        #expect(manager.detailPath.count == 1)

        manager.selectedCategory = .collections
        #expect(manager.detailPath.count == 1)

        manager.detailPath.append(DetailRoute.sources(MediaCollection.makeDraft()))
        manager.selectedCategory = .playlists
        #expect(manager.detailPath.isEmpty)
    }
}
