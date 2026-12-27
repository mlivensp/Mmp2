//
//  ImportService.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/2/26.
//

import Foundation
import SwiftData
import os

struct ImportService {
    
    private let context: ModelContext
    private let iso8601Parser =
    Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    
    init(context: ModelContext) {
        self.context = context
    }
    
    fileprivate func importData(_ exchangeFile: ExchangeFile) throws {
        importSettings(exchangeFile.settings)
        let (sourceMap, clipMap) = try importMediaCollections(exchangeFile.mediaCollections)
        let playlistGroupMap = importPlaylistGroups(exchangeFile.playlistGroups)
        importPlaylists(exchangeFile.playlists, playlistGroupMap: playlistGroupMap, sourceMap: sourceMap, clipMap: clipMap)
    }
    
    func importFile(from data: Data) throws {
        
        let decoder = JSONDecoder()
        let versionInfo: ExchangeFileHeader
        
        do {
            versionInfo = try decoder.decode(
                ExchangeFileHeader.self,
                from: data
            )
        } catch {
            versionInfo = ExchangeFileHeader(version: VersionInfo(major: 1, minor: 0))
        }
        
        do {
            let exchangeFile: ExchangeFile
            switch versionInfo.version.major {
            case 1:
                let exchangeFileV1 = try decoder.decode(ExchangeFileV1.self, from: data)
                exchangeFile = ExchangeFile(os: exchangeFileV1.os, version: exchangeFileV1.version, settings: exchangeFileV1.settings, mediaCollections: exchangeFileV1.mediaCollections, playlistGroups: exchangeFileV1.playlistGroups, playlists: exchangeFileV1.playlists)
            default:
                throw AppError.unknownImportVersion("\(versionInfo.version.major).\(versionInfo.version.minor)")
            }
            
            try importData(exchangeFile)
            
            try context.save()
        } catch let DecodingError.dataCorrupted(context) {
            Log.import.error("Data corrupted")
            Log.import.error("Path: \(context.codingPath)")
            Log.import.error("Description: \(context.debugDescription)")
        }
        catch let DecodingError.keyNotFound(key, context) {
            Log.import.error("Key not found: \(key.stringValue)")
            Log.import.error("Path: \(context.codingPath)")
            Log.import.error("Description: \(context.debugDescription)")
        }
        catch let DecodingError.typeMismatch(type, context) {
            Log.import.error("Type mismatch: \(type)")
            Log.import.error("Path: \(context.codingPath)")
            Log.import.error("Description: \(context.debugDescription)")
        }
        catch let DecodingError.valueNotFound(type, context) {
            Log.import.error("Value not found: \(type)")
            Log.import.error("Path: \(context.codingPath)")
            Log.import.error("Description: \(context.debugDescription)")
        } catch {
            Log.import.error("\(error.localizedDescription)")
        }
    }
    
    // MARK: Settings
    private func importSettings(_ settingsExchange: SettingsExchange) {
        let settings = Settings.makeDraft(
            startupLocation: settingsExchange.startupLocation,
            theme: settingsExchange.theme
        )
        
        context.insert(settings)
    }
    
    // MARK: MediaCollections
    private func importMediaCollections(_ mediaCollectionBundles: [MediaCollectionAggregateExchange]) throws -> (sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
        var sourceMap: [UUID: Source] = [:]
        var clipMap: [UUID: Clip] = [:]
        
        for mediaCollectionBundle in mediaCollectionBundles {
            var sourceGroupMap: [UUID: SourceGroup] = [:]
            let mediaCollection = importMediaCollection(mediaCollectionBundle.mediaCollection)
            
            if let sourceGroups = mediaCollectionBundle.sourceGroups {
                sourceGroupMap = importSourceGroups(mediaCollection, sourceGroups)
            }
            
            if let sources = mediaCollectionBundle.sources {
                importSources(mediaCollection, sources, sourceGroupMap: sourceGroupMap, sourceMap: &sourceMap, clipMap: &clipMap)
            }
            
            let resequencer = CollectionResequencingService(context: context)
            try resequencer.resequenceSourcesAndSourceGroups(for: mediaCollection)
        }
        
        return (sourceMap: sourceMap, clipMap: clipMap)
    }
    
    private func importMediaCollection(_ mediaCollectionExchange: MediaCollectionExchange) -> MediaCollection {
        let mediaCollection = MediaCollection.makeDraft(
            name: mediaCollectionExchange.name,
            notes: mediaCollectionExchange.notes)
        context.insert(mediaCollection)
        Log.import.notice("Imported MediaCollection \(mediaCollectionExchange.name)")
        return mediaCollection
    }
    
    // MARK: SourceGroups
    private func importSourceGroups(_ mediaCollection: MediaCollection, _ sourceGroupExchanges: [SourceGroupExchange]) -> [UUID: SourceGroup] {
        var sourceGroupMap: [UUID: SourceGroup] = [:]
        
        for sourceGroupExchange in sourceGroupExchanges {
            let sourceGroup = SourceGroup.makeDraft(
                name: sourceGroupExchange.name,
                sortOrder: sourceGroupExchange.sortOrder,
                isExpanded: sourceGroupExchange.isExpanded
            )
            mediaCollection.sourceGroups.append(sourceGroup)
            sourceGroupMap[sourceGroupExchange.id] = sourceGroup
        }
        
        return sourceGroupMap
    }
    
    // MARK: Sources
    private func importSources(_ mediaCollection: MediaCollection, _ sourceBundles: [SourceAggregateExchange], sourceGroupMap: [UUID: SourceGroup], sourceMap: inout [UUID: Source], clipMap: inout [UUID: Clip]) {
        
        for sourceBundle in sourceBundles {
            let playback = importPlayback(sourceBundle.playback)
            let source = importSource(mediaCollection, sourceBundle.source, playback, sourceGroupMap)
            sourceMap[sourceBundle.source.id] = source
            
            if let clipBundles = sourceBundle.clips {
                source.clips = clipBundles.map {
                    importClipBundle(source, $0, clipMap: &clipMap) }
            }
        }
    }
    
    private func importSource(_ mediaCollection: MediaCollection, _ sourceExchange: SourceExchange, _ playback: Playback, _ sourceGroupMap: [UUID: SourceGroup]) -> Source {
        var sourceGroup: SourceGroup? = nil        
        if let sourceGroupId = sourceExchange.sourceGroupId {
            sourceGroup = sourceGroupMap[sourceGroupId]
        }

        let lastPlayed: Date?
        
        if let lastPlayedValue = sourceExchange.lastPlayed {
            do {
                lastPlayed = try iso8601Parser.parse(lastPlayedValue)
            } catch {
                Log.import.error("Attempt to parse invalid date: '\(lastPlayedValue)'")
                lastPlayed = nil
            }
        } else {
            lastPlayed = nil
        }
        
        let source = Source.makeDraft(
            name: sourceExchange.name,
            sortOrder: sourceExchange.sortOrder,
            measure1Start: sourceExchange.measure1Start,
            isFavorite: sourceExchange.isFavorite,
            isExpanded: sourceExchange.isExpanded,
            bpm: sourceExchange.bpm,
            path: sourceExchange.path,
            duration: sourceExchange.duration,
            isArchived: sourceExchange.isArchived,
            lastPlayed: lastPlayed,
            numberTimesPlayed: sourceExchange.numberTimesPlayed,
            notes: sourceExchange.notes,
            mediaCollection: mediaCollection,
            playback: playback,
            sourceGroup: sourceGroup
        )
        context.insert(source)
        Log.import.notice("Imported Source \(sourceExchange.name)")
        return source
    }
    
    // MARK: Clips
    private func importClipBundle(_ source: Source, _ clipBundle: ClipAggregateExchange, clipMap: inout [UUID: Clip]) -> Clip {
        let playback = importPlayback(clipBundle.playback)
        let clip = importClip(source, playback, clipBundle.clip)
        clipMap[clipBundle.clip.id] = clip
        return clip
    }
    
    private func importClip(_ source: Source, _ playback: Playback, _ clipExchange: ClipExchange) -> Clip {
        let lastPlayed: Date?
        
        if let lastPlayedValue = clipExchange.lastPlayed {
            do {
                lastPlayed = try iso8601Parser.parse(lastPlayedValue)
            } catch {
                Log.import.error("Attempt to parse invalid date: '\(lastPlayedValue)'")
                lastPlayed = nil
            }
        } else {
            lastPlayed = nil
        }
        
        let clip = Clip.makeDraft(
            name: clipExchange.name,
            startSeconds: clipExchange.startTime,
            endSeconds: clipExchange.endTime,
            firstMeasure: clipExchange.firstMeasure,
            lastMeasure: clipExchange.lastMeasure,
            isFavorite: clipExchange.isFavorite,
            bpm: clipExchange.bpm,
            duration: clipExchange.duration,
            lastPlayed: lastPlayed,
            numberTimesPlayed: clipExchange.numberTimesPlayed,
            notes: clipExchange.notes,
            source: source,
            playback: playback)
        Log.import.notice("Imported Clip \(clipExchange.name)")
        return clip
    }
    
    // MARK: Playback
    private func importPlayback(_ playbackExchange: PlaybackExchange) -> Playback {
        let playback = Playback.makeDraft(timesToPlay: playbackExchange.timesToPlay)
        
        if let constantExchange = playbackExchange.constant {
            playback.playbackConstant = importPlaybackConstant(constantExchange)
        } else if let progressionExchange = playbackExchange.progression {
            playback.playbackProgression = importPlaybackProgression(progressionExchange)
        } else if let sequencesExchange = playbackExchange.sequence {
            let sequences = importPlaybackSequences(sequencesExchange)
            playback.playbackSequences = []
            for sequence in sequences {
                playback.playbackSequences?.append(sequence)
            }
        }
        context.insert(playback)
        return playback
    }
    
    private func importPlaybackConstant(_ playbackConstantExchange: PlaybackConstantExchange) -> PlaybackConstant {
        PlaybackConstant(value: playbackConstantExchange.value)
    }
    
    private func importPlaybackProgression(_ progressionExchange: PlaybackProgressionExchange) -> PlaybackProgression {
        PlaybackProgression.makeDraft(
            start: progressionExchange.start,
            increment: progressionExchange.increment,
            max: progressionExchange.max,
            timesToPlayEach: progressionExchange.timesToPlayEach
        )
    }
    
    private func importPlaybackSequences(_ sequencesExchange: [PlaybackSequenceExchange]) -> [PlaybackSequence] {
        var sequences: [PlaybackSequence] = []
        for sequenceExchange in sequencesExchange {
            let sequence = PlaybackSequence.makeDraft(
                playOrder: sequenceExchange.playOrder,
                value: sequenceExchange.value,
                timesToPlay: sequenceExchange.timesToPlay
            )
            sequences.append(sequence)
        }
        
        return sequences
    }
    
    // MARK: PlaylistGroups
    private func importPlaylistGroups(_ playlistGroupExchanges: [PlaylistGroupExchange]) -> [String: PlaylistGroup] {
        var playlistGroupMap: [String: PlaylistGroup] = [:]
        for playlistGroupExchange in playlistGroupExchanges {
            // TODO: add import for PlaylistGroup.isExpanded
            let playlistGroup = PlaylistGroup.makeDraft(name: playlistGroupExchange.name)
            context.insert(playlistGroup)
            playlistGroupMap[playlistGroupExchange.name] = playlistGroup
        }
        
        return playlistGroupMap
    }
    
    // MARK: Playlists
    private func importPlaylists(_ playlistAggregates: [PlaylistAggregateExchange], playlistGroupMap: [String: PlaylistGroup], sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
        for playlistAggregate in playlistAggregates {
            let playlist = importPlaylist(playlistAggregate.playlist)
            
            if let groupNames = playlistAggregate.playlistGroupNames {
                importPlaylistGroupMembers(playlist, groupNames, playlistGroupMap: playlistGroupMap)
            }
            
            importPlaylistItems(playlist, playlistAggregate.playlistItems, sourceMap: sourceMap, clipMap: clipMap)
        }
    }
    
    private func importPlaylist(_ playlistExchange: PlaylistExchange) -> Playlist {
        let playlist = Playlist.makeDraft(
            name: playlistExchange.name,
            shuffle: playlistExchange.shuffle,
            defaultSecondsToDelay: playlistExchange.defaultSecondsToDelay,
            duration: playlistExchange.duration,
            timesToPlay: playlistExchange.timesToPlay,
            notes: playlistExchange.notes)
        context.insert(playlist)
        Log.import.notice("Imported Playlist \(playlistExchange.name)")
        return playlist
    }
    
    // MARK: PlaylistGroupMembers
    private func importPlaylistGroupMembers(_ playlist: Playlist, _ groupNames: [String], playlistGroupMap: [String: PlaylistGroup]) {
        for groupName in groupNames {
            if let playlistGroup = playlistGroupMap[groupName] {
                let playlistGroupMember = PlaylistGroupItem(playlistGroup: playlistGroup, playlist: playlist)
                context.insert(playlistGroupMember)
                Log.import.notice("Imported PlaylistGroupMember \(groupName):\(playlist.primitiveName)")
            } else {
                Log.import.warning("PlaylistGroup '\(groupName)' not found.")
            }
        }
    }
    
    // MARK: PlaylistItems
    private func importPlaylistItems(_ playlist: Playlist, _ playlistItemBundles: [PlaylistItemAggregateExchange], sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
        for playlistItemBundle in playlistItemBundles {
            importPlaylistItemBundle(playlist, playlistItemBundle, sourceMap: sourceMap, clipMap: clipMap)
        }
    }
    
    private func importPlaylistItemBundle(_ playlist: Playlist, _ playlistItemBundle: PlaylistItemAggregateExchange, sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
        var playback: Playback? = nil
        
        if let playbackExchange = playlistItemBundle.playback {
            playback = importPlayback(playbackExchange)
        }
        
        importPlaylistItem(playlist, playback, playlistItemExchange: playlistItemBundle.playlistItem, sourceMap: sourceMap, clipMap: clipMap)
    }
    
    private func importPlaylistItem(_ playlist: Playlist, _ playback: Playback?, playlistItemExchange: PlaylistItemExchange, sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
        var source: Source? = nil
        var clip: Clip? = nil
        
        if let sourceId = playlistItemExchange.sourceId {
            source = sourceMap[sourceId]
        } else if let clipId = playlistItemExchange.clipId {
            clip = clipMap[clipId]
        }
        
        let playlistItem = PlaylistItem.makeDraft(
            playOrder: playlistItemExchange.playOrder,
            secondsToDelayOverride: playlistItemExchange.secondsToDelayOverride,
            source: source,
            clip: clip,
            playback: playback)
        playlist.playlistItems.append(playlistItem)
        context.insert(playlistItem)
        let itemName = source?.primitiveName ?? clip?.primitiveName ?? "-- Unknown Item --"
        Log.import.notice("Imported PlaylistMember \(itemName)")
    }
    
    
    // MARK: Helper functions
    func timeInterval(from timeString: String) -> TimeInterval? {
        let components = timeString.split(separator: ":")
        
        switch components.count {
        case 3:
            guard
                let hours = Double(components[0]),
                let minutes = Double(components[1]),
                let seconds = Double(components[2])
                    else {
                return nil
            }
            
            return hours * 3600 + minutes * 60 + seconds
            
        case 2:
            guard
                let minutes = Double(components[0]),
                let seconds = Double(components[1])
                    else {
                return nil
            }
            
            return minutes * 60 + seconds
            
        case 1:
            return Double(components[0])
            
        default:
            return nil
        }
    }
}
