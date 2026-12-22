//
//  SleepPreventionManager.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 12/18/26.
//

import Foundation

@MainActor
final class SleepPreventionManager {
    private var activity: NSObjectProtocol?

    func start() {
        guard activity == nil else { return }

        activity = ProcessInfo.processInfo.beginActivity(
            options: [
                .userInitiated,
                .idleSystemSleepDisabled,
                .idleDisplaySleepDisabled
            ],
            reason: "Media playback in progress"
        )
    }

    func stop() {
        guard let activity else { return }

        ProcessInfo.processInfo.endActivity(activity)
        self.activity = nil
    }

    deinit {
        if let activity {
            ProcessInfo.processInfo.endActivity(activity)
        }
    }
}
