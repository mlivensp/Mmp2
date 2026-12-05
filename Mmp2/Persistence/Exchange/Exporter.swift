//
//  Exporter.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 11/29/26.
//

import Foundation
import SwiftData

struct Exporter {
    let context: ModelContext
    
    init(context: ModelContext) {
        self.context = context
    }
    
    func export() throws -> Data {
        let exchangeFile = try buildExportFile()
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        
        return try encoder.encode(exchangeFile)
    }
    
    private func buildExportFile() throws -> ExchangeFile {
        var sourceMap: [PersistentIdentifier: UUID] = [:]
        var clipMap: [PersistentIdentifier: UUID] = [:]
        
        let mediaCollections = try fetchMediaCollections()
        let playlistGroups = try fetchPlaylistGroups()
        let playlists = try fetchPlaylists()
        
        let exchangeFile = ExchangeFile(
            os: "MacOS",
            version: VersionInfo(major: 1, minor: 0),
            settings: SettingsExchange(startupLocation: "Media", theme: "system"),
            mediaCollections: mediaCollections.map { makeMediaCollectionBundleExchange($0, sourceMap: &sourceMap, clipMap: &clipMap) },
            playlistGroups: playlistGroups.map { makePlaylistGroupsExchange($0) },
            playlists: playlists.map { makePlaylistBundleExchange($0, sourceMap: sourceMap, clipMap: clipMap) }
            )
        return exchangeFile
    }
    
    // MARK: MediaCollectionBundle
    private func makeMediaCollectionBundleExchange(
        _ mediaCollection: MediaCollection,
        sourceMap: inout [PersistentIdentifier: UUID],
        clipMap: inout [PersistentIdentifier: UUID]) -> MediaCollectionBundleExchange {
            
            var sourceGroupMap: [PersistentIdentifier: UUID] = [:]
            let mediaCollectionExchange = MediaCollectionExchange(
                id: UUID(),
                name: mediaCollection.primitiveName,
                notes: mediaCollection.notes)
            let sourceGroupExchangeList = mediaCollection.sourceGroups.map { makeSourceGroupExchange($0, sourceGroupMap: &sourceGroupMap) }
            let sourceBundleExchangeList = mediaCollection.sources.map { makeSourceBundleExchange($0, sourceGroupMap: sourceGroupMap, sourceMap: &sourceMap, clipMap: &clipMap)}
            return MediaCollectionBundleExchange(mediaCollection: mediaCollectionExchange, sourceGroups: sourceGroupExchangeList, sources: sourceBundleExchangeList)
        }
    
    // MARK: SourceGroup
    private func makeSourceGroupExchange(_ sourceGroup: SourceGroup, sourceGroupMap: inout [PersistentIdentifier: UUID]) -> SourceGroupExchange {
        let uuid = UUID()
        sourceGroupMap[sourceGroup.persistentModelID] = uuid
        return SourceGroupExchange(
            id: uuid,
            name: sourceGroup.primitiveName,
            sortOrder: sourceGroup.sortOrder,
            isExpanded: sourceGroup.isExpanded)
    }
    
    // MARK: SourceBundle
    private func makeSourceBundleExchange(
        _ source: Source,
        sourceGroupMap: [PersistentIdentifier: UUID],
        sourceMap: inout [PersistentIdentifier: UUID],
        clipMap: inout [PersistentIdentifier: UUID]) -> SourceBundleExchange {
            
            var clips: [ClipBundleExchange]? = nil
            
            let sourceExchange = makeSourceExchange(source, sourceGroupMap: sourceGroupMap, sourceMap: &sourceMap)
            let playbackExchange = makePlaybackExchange(source.playback)
            
            if !source.clips.isEmpty {
                clips = makeClipBundleList(source.clips, clipMap: &clipMap)
            }
            return SourceBundleExchange(
                source: sourceExchange,
                playback: playbackExchange,
                clips: clips
            )
        }
    
    private func makeSourceExchange(_ source: Source, sourceGroupMap: [PersistentIdentifier: UUID], sourceMap: inout [PersistentIdentifier: UUID]) -> SourceExchange {
        let uuid = UUID()
        sourceMap[source.persistentModelID] = uuid
        let sourceGroupId: UUID?
        
        if let sourceGroupPersistentId = source.sourceGroup?.persistentModelID {
            sourceGroupId = sourceGroupMap[sourceGroupPersistentId]
        } else {
            sourceGroupId = nil
        }
        
        return SourceExchange(
            id: uuid,
            sourceGroupId: sourceGroupId,
            name: source.primitiveName,
            sortOrder: source.sortOrder,
            measure1Start: source.measure1Start?.timeIntervalString,
            isExpanded: source.isExpanded,
            isFavorite: source.isFavorite,
            bpm: source.bpm,
            path: source.path,
            duration: source.duration.timeIntervalString,
            isArchived: source.isArchived,
            lastPlayed: source.lastPlayed?.ISO8601Format(),
            numberTimesPlayed: source.numberTimesPlayed,
            notes: source.notes)
    }
    
    // MARK: ClipBundle
    private func makeClipBundleList(_ clips: [Clip], clipMap: inout [PersistentIdentifier: UUID]) -> [ClipBundleExchange] {
        var clipBundles: [ClipBundleExchange] = []
        for clip in clips {
            let clipExchange = makeClipExchange(clip, clipMap: &clipMap)
            let playbackExchange = makePlaybackExchange(clip.playback)
            let clipBundle = ClipBundleExchange(clip: clipExchange, playback: playbackExchange)
            clipBundles.append(clipBundle)
        }
        
        return clipBundles
    }
    
    private func makeClipExchange(_ clip: Clip, clipMap: inout [PersistentIdentifier: UUID]) -> ClipExchange {
        let uuid = UUID()
        clipMap[clip.persistentModelID] = uuid
        return ClipExchange(
            id: uuid,
            name: clip.primitiveName,
            startTime: clip.startSeconds.timeIntervalString,
            endTime: clip.endSeconds.timeIntervalString,
            firstMeasure: clip.firstMeasure,
            lastMeasure: clip.lastMeasure,
            isFavorite: clip.isFavorite,
            bpm: clip.bpm,
            duration: clip.duration.timeIntervalString,
            lastPlayed: clip.lastPlayed?.ISO8601Format(),
            numberTimesPlayed: clip.numberTimesPlayed,
            notes: clip.notes)
    }
    
    // MARK: Playback
    private func makePlaybackExchange(_ playback: Playback) -> PlaybackExchange {
        var constant: PlaybackConstantExchange? = nil
        var progression: PlaybackProgressionExchange? = nil
        var sequences: [PlaybackSequenceExchange]? = nil
        
        if let playbackConstant = playback.playbackConstant {
            constant = PlaybackConstantExchange(value: playbackConstant.value)
        } else if let playbackProgression = playback.playbackProgression {
            progression = PlaybackProgressionExchange(
                start: playbackProgression.start,
                increment: playbackProgression.increment,
                max: playbackProgression.max,
                timesToPlayEach: playbackProgression.timesToPlayEach)
        } else if let playbackSequences = playback.playbackSequences {
            sequences = []
            for playbackSequence in playbackSequences {
                let sequence = PlaybackSequenceExchange(
                    playOrder: playbackSequence.playOrder,
                    value: playbackSequence.value,
                    timesToPlay: playbackSequence.timesToPlay
                )
                sequences?.append(sequence)
            }
        }
        
        return PlaybackExchange(
            timesToPlay: playback.timesToPlay,
            constant: constant,
            progression: progression,
            sequences: sequences)
    }
    
    // MARK: PlaylistGroups
    private func makePlaylistGroupsExchange(_ playlistGroup: PlaylistGroup) -> PlaylistGroupExchange {
        PlaylistGroupExchange(name: playlistGroup.primitiveName)
    }
    
    // MARK: Playlists
    private func makePlaylistBundleExchange(_ playlist: Playlist, sourceMap: [PersistentIdentifier: UUID], clipMap: [PersistentIdentifier: UUID]) -> PlaylistBundleExchange {
        let playlistExchange = makePlaylistExchange(playlist)
        var playlistGroupNames: [String]? = nil
        
        if !playlist.groups.isEmpty {
            playlistGroupNames = playlist.groups.map { $0.playlistGroup.primitiveName }
        }
        
        let playlistItemExchanges = playlist.playlistItems.map { makePlaylistItemBundleExchange($0, sourceMap: sourceMap, clipMap: clipMap) }
        
        return PlaylistBundleExchange(playlist: playlistExchange, playistGroupNames: playlistGroupNames, playlistItems: playlistItemExchanges)
    }
    
    private func makePlaylistExchange(_ playlist: Playlist) -> PlaylistExchange {
        PlaylistExchange(
            name: playlist.primitiveName,
            shuffle: playlist.shuffle,
            defaultSecondsToDelay: playlist.defaultSecondsToDelay,
            duration: playlist.duration.timeIntervalString,
            timesToPlay: playlist.timesToPlay,
            notes: playlist.notes)
    }
    
    private func makePlaylistItemBundleExchange(_ playlistItem: PlaylistItem, sourceMap: [PersistentIdentifier: UUID], clipMap: [PersistentIdentifier: UUID]) -> PlaylistItemBundleExchange {
        var playbackExchange: PlaybackExchange? = nil
        let playlistItemExchange = makePlaylistItemExchange(playlistItem, sourceMap: sourceMap, clipMap: clipMap)
        
        if let playback = playlistItem.playback {
            playbackExchange = makePlaybackExchange(playback)
        }
        
        return PlaylistItemBundleExchange(playlistItem: playlistItemExchange, playback: playbackExchange)
    }
    
    private func makePlaylistItemExchange(_ playlistItem: PlaylistItem, sourceMap: [PersistentIdentifier: UUID], clipMap: [PersistentIdentifier: UUID]) -> PlaylistItemExchange {
        var sourceId: UUID? = nil
        var clipId: UUID? = nil
        
        if let source = playlistItem.source {
            sourceId = sourceMap[source.persistentModelID]
        } else if let clip = playlistItem.clip {
            clipId = clipMap[clip.persistentModelID]
        }
        
        return PlaylistItemExchange(sourceId: sourceId, clipId: clipId, playOrder: playlistItem.playOrder, secondsToDelayOverride: playlistItem.secondsToDelayOverride)
    }
    
    // MARK: Fetches
    private func fetchMediaCollections() throws -> [MediaCollection] {
        try context.fetch(FetchDescriptor<MediaCollection>(sortBy: [
            SortDescriptor(\.name_normalized),
            SortDescriptor(\.primitiveName)
        ]))
    }
    
    private func fetchPlaylistGroups() throws -> [PlaylistGroup] {
        try context.fetch(FetchDescriptor<PlaylistGroup>(sortBy: [
            SortDescriptor(\.name_normalized),
            SortDescriptor(\.primitiveName)
        ]))
    }
    
    private func fetchPlaylists() throws -> [Playlist] {
        try context.fetch(FetchDescriptor<Playlist>(sortBy: [
            SortDescriptor(\.name_normalized),
            SortDescriptor(\.primitiveName)
        ]))
    }
}
