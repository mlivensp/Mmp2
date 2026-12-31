//
//  PlaylistEditViewModel.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/7/26.
//

import Foundation
import os
import SwiftData

extension PlaylistEditView {
    @Observable
    final class ViewModel {
        let playlist: Playlist
        let context: ModelContext
        
        private var defaultDelay: Int
        public var shuffle: Bool
        private var timesToPlay: Int?
        public var playlistItems: [PlaylistItemViewModel]
        
        private var storedNameString: String
        private var storedDefaultDelayString: String
        private var storedTimesToPlayString: String
        public var notes: String
        
        public var nameError: String?
        public var defaultDelayError: String?
        public var timesToPlayError: String?
        
        init(playlist: Playlist, context: ModelContext) {
            self.playlist = playlist
            self.context = context
            
            self.storedNameString = playlist.primitiveName
            self.shuffle = playlist.shuffle
            self.defaultDelay = playlist.defaultSecondsToDelay
            self.storedDefaultDelayString = String(playlist.defaultSecondsToDelay)
            self.timesToPlay = playlist.timesToPlay
            
            if let timesToPlay = playlist.timesToPlay {
                self.storedTimesToPlayString = String(timesToPlay)
            } else {
                self.storedTimesToPlayString = ""
            }
            
            self.notes = playlist.notes ?? ""
            
            playlistItems = playlist.playlistItems
                .map { try! PlaylistItemViewModel(playlistItem: $0, context: context) }
                .sorted { $0.sortOrder < $1.sortOrder }
        }
        
        // MARK: Editable fields
        
        var name: String {
            get { return storedNameString }
            set {
                storedNameString = newValue
                
                let result = validateName(storedNameString)
                applyNameValidationResult(result)
            }
        }
        
        var defaultDelayString: String {
            get { return storedDefaultDelayString }
            set {
                storedDefaultDelayString = newValue
                let result = validateDefaultDelay(storedDefaultDelayString)
                applyDefaultDelayValidationResult(result)
            }
        }
        
        var timesToPlayString : String {
            get { return storedTimesToPlayString }
            set {
                storedTimesToPlayString = newValue
                let result = validateTimesToPlay(storedTimesToPlayString)
                applyTimesToPlayResult(result)
            }
        }
        
        public var groupItems: [PlaylistGroupItem] {
            playlist.groups
                .sorted { $0.playlistGroup.name_normalized < $1.playlistGroup.name_normalized }
        }
        
        // MARK: Validation
        
        fileprivate func validateName(_ nameValue: String) -> ValidationResult<String> {
            if nameValue.trimmingCharacters(in: .whitespaces).isEmpty {
                return .failure("Name is required.")
            }
            
            return validateNameUniqueness(nameValue, playlist: playlist)
        }
        
        fileprivate func validateNameUniqueness(_ nameValue: String, playlist: Playlist) -> ValidationResult<String> {
            
            var playlistsToCheck: [Playlist]
            
            
            let repo = PlaylistRepository(context: context)
            let existingPlaylists: [Playlist]
            do {
                existingPlaylists = try repo.fetchAll()
            } catch {
                Log.persistence.error("PlaylistRepository.fetchAll \(error.localizedDescription)")
                return .failure("An error occured validating the name.")
            }
            
            if playlist.isNew {
                playlistsToCheck = existingPlaylists
            } else {
                playlistsToCheck = existingPlaylists.filter { $0.persistentModelID != playlist.persistentModelID}
            }
            
            let sameNamePlaylists = playlistsToCheck.filter{ $0.primitiveName == nameValue }
            
            if sameNamePlaylists.isEmpty {
                return .success(nameValue)
            } else {
                return .failure("A playlist with this name already exists.")
            }
        }
        
        private func validateDefaultDelay(_ defaultDelayValue: String) -> ValidationResult<Int> {
            guard let defaultDelay = Int(defaultDelayValue),
                  defaultDelay >= 0 else {
                return .failure("The value must be a number 0 or greater.")
            }
            return .success(defaultDelay)
        }
        
        private func validateTimesToPlay(_ timesToPlayValue: String) -> ValidationResult<Int?> {
            guard !timesToPlayValue.isEmpty else {
                return .success(nil)
            }
            
            guard let timesToPlay = Int(timesToPlayValue),
                  timesToPlay > 0 else {
                return .failure("The value must be empty or a number greater than 0.")
            }
            return .success(timesToPlay)
        }
        
        var isValid: Bool {
            nameError == nil
            && defaultDelayError == nil
            && timesToPlayError == nil
            && playlistItems.reduce(true) { isValid, playlistItemVM in
                isValid && playlistItemVM.isValid
            }
        }
        
        var isDirty: Bool {
            storedNameString != playlist.primitiveName
            || defaultDelay != playlist.defaultSecondsToDelay
            || timesToPlay != playlist.timesToPlay
            || shuffle != playlist.shuffle
            || notes != (playlist.notes ?? "")
            || itemsAddedRemovedOrReordered
            || playlistItems.reduce(false) { result, playlistItemVM in
                result || playlistItemVM.isDirty
            }
        }
        
        private var itemsAddedRemovedOrReordered: Bool {
            let editedIds = playlistItems
                .sorted { $0.sortOrder < $1.sortOrder }
                .map(\.id)
            let savedIds = playlist.playlistItems
                .sorted { $0.playOrder < $1.playOrder }
                .map(\.persistentModelID)
            
            return editedIds != savedIds
        }
        
        func validate() -> Bool {
            let validateNameResult = validateName(storedNameString)
            applyNameValidationResult(validateNameResult)
            
            let defaultDelayResult = validateDefaultDelay(storedDefaultDelayString)
            applyDefaultDelayValidationResult(defaultDelayResult)

            let timesToPlayResult = validateTimesToPlay(storedTimesToPlayString)
            applyTimesToPlayResult(timesToPlayResult)
            
            return isValid
        }
        
        
        // MARK: Apply validation results
        
        private func applyNameValidationResult(_ result: ValidationResult<String>) {
            switch result {
            case .success:
                nameError = nil
            case .failure(let message):
                nameError = message
            }
        }
        
        private func applyDefaultDelayValidationResult(_ result: ValidationResult<Int>) {
            switch result {
                
            case .success(let value):
                defaultDelay = value
                defaultDelayError = nil
            case .failure(let message):
                defaultDelayError = message
            }
        }
        
        private func applyTimesToPlayResult(_ result: ValidationResult<Int?>) {
            switch result {
                
            case .success(let value):
                timesToPlay = value
                timesToPlayError = nil
            case .failure(let message):
                timesToPlayError = message
            }
        }
        
        // MARK: Save
        
        func updatePlaylistItems() throws {
            // remove playlistItems that have been deleted
            for playlistItem in playlist.playlistItems {
                let index = playlistItems.firstIndex(where: { $0.id == playlistItem.persistentModelID })
                
                if index == nil {
                    context.delete(playlistItem)
                }
            }
            
            // add playlistItems that have been added
            for playlistItemVM in playlistItems {
                if playlistItemVM.isNew {
                    playlist.playlistItems.append(playlistItemVM.playlistItem)
                }
            }
            
            var sortOrder = 1
            let sortedPlaylistItemVMs = playlistItems.sorted { $0.sortOrder < $1.sortOrder }
            for playlistItemVM in sortedPlaylistItemVMs {
                playlistItemVM.playlistItem.playOrder = sortOrder
                sortOrder += 1
                try playlistItemVM.apply(to: playlistItemVM.playlistItem, context: context)
            }
        }
        
        func discardChanges() {
            playlistItems.forEach {
                $0.discardChanges()
            }
        }
        
        func save() throws {
            guard validate() else {
                throw AppError.attemptToSaveInvalidState("PlaylistEditViewModel")
            }
            
            playlist.primitiveName = name
            playlist.name_normalized = name.normalizedForSearch
            playlist.shuffle = shuffle
            playlist.defaultSecondsToDelay = defaultDelay
            playlist.timesToPlay = timesToPlay
            playlist.notes = notes.isEmpty ? nil : notes
            
            try updatePlaylistItems()
            
            try context.save()
        }
        
        // MARK: move playlist items
        
        /// Based on the displayed order, which can differ from the array order.
        func canMoveUp(_ item: PlaylistItemViewModel) -> Bool {
            playlistItems.contains { $0.sortOrder < item.sortOrder }
        }
        
        func canMoveDown(_ item: PlaylistItemViewModel) -> Bool {
            playlistItems.contains { $0.sortOrder > item.sortOrder }
        }
        
        func moveItemUp(_ item: PlaylistItemViewModel) {
            let sortedItems = playlistItems.sorted { $0.sortOrder < $1.sortOrder }
            guard let index = sortedItems.firstIndex(where: {
                $0.id == item.id
            }) else {
                return
            }
            
            guard index > 0 else {
                return
            }
            
            let current = sortedItems[index]
            let previous = sortedItems[index - 1]
            
            let temp = current.sortOrder
            current.sortOrder = previous.sortOrder
            previous.sortOrder = temp
        }
        
        func moveItemDown(_ item: PlaylistItemViewModel) {
            let sortedItems = playlistItems.sorted { $0.sortOrder < $1.sortOrder }
            guard let index = sortedItems.firstIndex(where: {
                $0.id == item.id
            }) else {
                return
            }
            
            guard index < sortedItems.count - 1 else {
                return
            }
            
            let current = sortedItems[index]
            let next = sortedItems[index + 1]
            
            let temp = current.sortOrder
            current.sortOrder = next.sortOrder
            next.sortOrder = temp
        }
        
        // MARK: Delete group
        func removeGroupMembership(_ groupItem: PlaylistGroupItem) {
            context.delete(groupItem)

            do {
                try context.save()
            }
            catch {
                print(error)
            }
        }
    }
}
