//
//  AudioManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 5/14/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import AudioToolbox
import AVFoundation
import MediaPlayer
import UIKit

final class AudioManager: HoundManagerProtocol {

    private enum LocalConstant {
        static let workerQueueLabel = "com.hound.audio-manager.worker"
        static let vibrationRepeatDelay: TimeInterval = 1.0
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Features.deviceFeedback.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = AudioManager()

    private var didInitialize = false

    private var sharedPlayer: AVAudioPlayer?
    private var shouldVibrate = false
    private let workerQueue = DispatchQueue(label: LocalConstant.workerQueueLabel, qos: .userInitiated)

    private init() {}

    var isPlaying: Bool {
        sharedPlayer?.isPlaying ?? false
    }

    private func playSound(named name: String, volume: Float, mixWithOthers: Bool, numberOfLoops: Int) {
        workerQueue.async {
            guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }
            do {
                self.stopAudioLocked()
                self.sharedPlayer = try AVAudioPlayer(contentsOf: url)
                self.sharedPlayer?.numberOfLoops = numberOfLoops
                self.sharedPlayer?.volume = volume

                let options: AVAudioSession.CategoryOptions = mixWithOthers ? [.mixWithOthers] : []
                try AVAudioSession.sharedInstance().setCategory(.playback, options: options)
                try AVAudioSession.sharedInstance().setActive(true)
                self.sharedPlayer?.play()
            }
            catch {
                HoundLogger.Features.deviceFeedback.error("AudioManager.playSound: Encountered an error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - General Audio
    func playAudio(audioPath: String, numberOfLoops: Int) {
        playSound(named: audioPath, volume: 1.0, mixWithOthers: true, numberOfLoops: numberOfLoops)
    }

    func stopAudio() {
        workerQueue.async {
            self.stopAudioLocked()
        }
    }

    private func stopAudioLocked() {
        shouldVibrate = false
        sharedPlayer?.stop()
    }

    // MARK: - Silent Audio
    func playSilenceAudio() {
        playSound(named: "silence", volume: 0, mixWithOthers: true, numberOfLoops: -1)
    }

    // MARK: - Loud Audio
    func playLoudNotification() {
        guard UserConfiguration.isNotificationEnabled,
              UserConfiguration.isLoudNotificationEnabled,
              UIApplication.shared.applicationState == .background else { return }

        shouldVibrate = true
        func loopVibrate() {
            guard shouldVibrate else { return }
            AudioServicesPlayAlertSoundWithCompletion(SystemSoundID(kSystemSoundID_Vibrate)) {
                self.workerQueue.asyncAfter(deadline: .now() + LocalConstant.vibrationRepeatDelay, execute: loopVibrate)
            }
        }
        loopVibrate()

        MPVolumeView.setVolume(1.0)
        playSound(named: UserConfiguration.notificationSound.rawValue.lowercased(), volume: 1.0, mixWithOthers: false, numberOfLoops: -1)
    }
}

extension MPVolumeView {
    static func setVolume(_ volume: Float) {
        DispatchQueue.main.async {
            let volumeView = MPVolumeView()
            guard let slider = volumeView.subviews.first(where: { $0 is UISlider }) as? UISlider else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                slider.value = volume
            }
        }
    }
}
