//
//  OfflineModeQueueManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/18/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class OfflineModeQueueManager: OfflineModeQueueHandling {

    private enum LocalConstant {
        static let queueLabel = "com.hound.offline-mode.queue-manager.queue"
    }

    private struct QueuedRequest {
        let behavior: OfflineModeManager.OfflineModeCheckBehavior
        let completion: OfflineModeManager.OfflineModeCheckCompletion
    }

    private let queue = DispatchQueue(label: LocalConstant.queueLabel, qos: .userInitiated)
    private var queuedRequests: [QueuedRequest] = []

    func enqueue(
        behavior: OfflineModeManager.OfflineModeCheckBehavior,
        completion: @escaping OfflineModeManager.OfflineModeCheckCompletion
    ) {
        queue.sync {
            let request = QueuedRequest(behavior: behavior, completion: completion)
            queuedRequests.append(request)
        }
    }

    func fulfill(with event: OfflineModeManager.OfflineModeCheckEvent) {
        let completionsToExecute: [OfflineModeManager.OfflineModeCheckCompletion] = queue.sync {
            guard queuedRequests.isEmpty == false else { return [] }

            var remainingRequests: [QueuedRequest] = []
            var completions: [OfflineModeManager.OfflineModeCheckCompletion] = []

            for request in queuedRequests {
                if request.behavior.shouldResolve(for: event) {
                    completions.append(request.completion)
                }
                else {
                    remainingRequests.append(request)
                }
            }

            queuedRequests = remainingRequests

            return completions
        }

        guard completionsToExecute.isEmpty == false else { return }

        for completion in completionsToExecute {
            completion(event)
        }
    }
}
