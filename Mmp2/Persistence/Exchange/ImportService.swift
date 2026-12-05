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
    
    fileprivate func importData(_ exchangeFile: ExchangeFile) {
        importSettings(exchangeFile.settings)
        //        importVersion(exchangeFile.version)
        let (sourceMap, clipMap) = importMediaCollections(exchangeFile.mediaCollections)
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
            
            importData(exchangeFile)
            
            try context.save()
        } catch {
            Log.persistence.error("Error importing data: \(error.localizedDescription)")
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
    private func importMediaCollections(_ mediaCollectionBundles: [MediaCollectionBundleExchange]) -> (sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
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
        }
        
        return (sourceMap: sourceMap, clipMap: clipMap)
    }
    
    private func importMediaCollection(_ mediaCollectionExchange: MediaCollectionExchange) -> MediaCollection {
        let mediaCollection = MediaCollection.makeDraft(
            name: mediaCollectionExchange.name,
            notes: mediaCollectionExchange.notes)
        context.insert(mediaCollection)
        Log.persistence.notice("MediaCollection \(mediaCollectionExchange.name)")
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
    private func importSources(_ mediaCollection: MediaCollection, _ sourceBundles: [SourceBundleExchange], sourceGroupMap: [UUID: SourceGroup], sourceMap: inout [UUID: Source], clipMap: inout [UUID: Clip]) {
        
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
        var measure1Start: Double? = nil
        var duration: Double = .zero
        
        if let sourceGroupId = sourceExchange.sourceGroupId {
            sourceGroup = sourceGroupMap[sourceGroupId]
        }
        
        if let measure1StartValue = sourceExchange.measure1Start {
            measure1Start = try? TimeFormatter.shared.seconds(from: measure1StartValue)
        }
        
        if let durationValue = timeInterval(from: sourceExchange.duration) {
            duration = durationValue
        }
        
        let lastPlayed: Date?
        
        if let lastPlayedValue = sourceExchange.lastPlayed {
            do {
                lastPlayed = try iso8601Parser.parse(lastPlayedValue)
            } catch {
                Log.persistence.error("Attempt to parse invalid date: '\(lastPlayedValue)'")
                lastPlayed = nil
            }
        } else {
            lastPlayed = nil
        }
        
        let source = Source.makeDraft(
            name: sourceExchange.name,
            sortOrder: sourceExchange.sortOrder,
            measure1Start: measure1Start,
            isFavorite: sourceExchange.isFavorite,
            isExpanded: sourceExchange.isExpanded,
            bpm: sourceExchange.bpm,
            path: sourceExchange.path,
            duration: duration,
            isArchived: sourceExchange.isArchived,
            lastPlayed: lastPlayed,
            numberTimesPlayed: sourceExchange.numberTimesPlayed,
            notes: sourceExchange.notes,
            mediaCollection: mediaCollection,
            playback: playback,
            sourceGroup: sourceGroup
        )
        context.insert(source)
        Log.persistence.notice("Source \(sourceExchange.name)")
        return source
    }
    
    // MARK: Clips
    private func importClipBundle(_ source: Source, _ clipBundle: ClipBundleExchange, clipMap: inout [UUID: Clip]) -> Clip {
        let playback = importPlayback(clipBundle.playback)
        let clip = importClip(source, playback, clipBundle.clip)
        clipMap[clipBundle.clip.id] = clip
        return clip
    }
    
    private func importClip(_ source: Source, _ playback: Playback, _ clipExchange: ClipExchange) -> Clip {
        let startSeconds: Double
        let endSeconds: Double
        
        do {
            startSeconds = try TimeFormatter.shared.seconds(from: clipExchange.startTime)
        } catch {
            Log.persistence.error("importing startSeconds value [\(clipExchange.startTime)]: \(error.localizedDescription)")
            startSeconds = .zero
        }
        
        do {
            endSeconds = try TimeFormatter.shared.seconds(from: clipExchange.endTime)
        } catch {
            Log.persistence.error("importing endSeconds value [\(clipExchange.endTime)]: \(error.localizedDescription)")
            endSeconds = .zero
        }
        
        let duration: Double
        if let durationValue = timeInterval(from: clipExchange.duration) {
            duration = durationValue
        } else {
            duration = .zero
        }
        
        let lastPlayed: Date?
        
        if let lastPlayedValue = clipExchange.lastPlayed {
            do {
                lastPlayed = try iso8601Parser.parse(lastPlayedValue)
            } catch {
                Log.persistence.error("Attempt to parse invalid date: '\(lastPlayedValue)'")
                lastPlayed = nil
            }
        } else {
            lastPlayed = nil
        }

        let clip = Clip.makeDraft(
            name: clipExchange.name,
            startSeconds: startSeconds,
            endSeconds: endSeconds,
            firstMeasure: clipExchange.firstMeasure,
            lastMeasure: clipExchange.lastMeasure,
            isFavorite: clipExchange.isFavorite,
            bpm: clipExchange.bpm,
            duration: duration,
            lastPlayed: lastPlayed,
            numberTimesPlayed: clipExchange.numberTimesPlayed,
            notes: clipExchange.notes,
            source: source,
            playback: playback)
        Log.persistence.notice("Clip \(clipExchange.name)")
        return clip
    }
    
    // MARK: Playback
    private func importPlayback(_ playbackExchange: PlaybackExchange) -> Playback {
        let playback = Playback.makeDraft(timesToPlay: playbackExchange.timesToPlay)
        
        if let constantExchange = playbackExchange.constant {
            playback.playbackConstant = importPlaybackConstant(constantExchange)
        } else if let progressionExchange = playbackExchange.progression {
            playback.playbackProgression = importPlaybackProgression(progressionExchange)
        } else if let sequencesExchange = playbackExchange.sequences {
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
    private func importPlaylists(_ playlistBundles: [PlaylistBundleExchange], playlistGroupMap: [String: PlaylistGroup], sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
        for playlistBundle in playlistBundles {
            let playlist = importPlaylist(playlistBundle.playlist)
            
            if let groupNames = playlistBundle.playistGroupNames {
                importPlaylistGroupMembers(playlist, groupNames, playlistGroupMap: playlistGroupMap)
            }
            
            importPlaylistItems(playlist, playlistBundle.playlistItems, sourceMap: sourceMap, clipMap: clipMap)
        }
    }
    
    private func importPlaylist(_ playlistExchange: PlaylistExchange) -> Playlist {
        let duration: Double
        
        if let durationValue = timeInterval(from: playlistExchange.duration) {
            duration = durationValue
        } else {
            duration = .zero
        }
        
        let playlist = Playlist.makeDraft(
            name: playlistExchange.name,
            shuffle: playlistExchange.shuffle,
            defaultSecondsToDelay: playlistExchange.defaultSecondsToDelay,
            duration: duration,
            timesToPlay: playlistExchange.timesToPlay,
            notes: playlistExchange.notes)
        context.insert(playlist)
        return playlist
    }
    
    // MARK: PlaylistGroupMembers
    private func importPlaylistGroupMembers(_ playlist: Playlist, _ groupNames: [String], playlistGroupMap: [String: PlaylistGroup]) {
        for groupName in groupNames {
            if let playlistGroup = playlistGroupMap[groupName] {
                let playlistGroupMember = PlaylistGroupItem(playlistGroup: playlistGroup, playlist: playlist)
                context.insert(playlistGroupMember)
            } else {
                Log.persistence.warning("PlaylistGroup '\(groupName)' not found.")
            }
        }
    }
    
    // MARK: PlaylistItems
    private func importPlaylistItems(_ playlist: Playlist, _ playlistItemBundles: [PlaylistItemBundleExchange], sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
        for playlistItemBundle in playlistItemBundles {
            importPlaylistItemBundle(playlist, playlistItemBundle, sourceMap: sourceMap, clipMap: clipMap)
        }
    }
    
    private func importPlaylistItemBundle(_ playlist: Playlist, _ playlistItemBundle: PlaylistItemBundleExchange, sourceMap: [UUID: Source], clipMap: [UUID: Clip]) {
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
