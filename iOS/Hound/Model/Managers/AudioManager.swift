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

enum AudioManager {
    private static var sharedPlayer: AVAudioPlayer?
    private static var shouldVibrate = false

    static var isPlaying: Bool {
        sharedPlayer?.isPlaying ?? false
    }

    private static func playSound(named name: String, volume: Float, mixWithOthers: Bool, numberOfLoops: Int) {
        DispatchQueue.global().async {
            guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }
            do {
                stopAudio()
                sharedPlayer = try AVAudioPlayer(contentsOf: url)
                sharedPlayer?.numberOfLoops = numberOfLoops
                sharedPlayer?.volume = volume

                let options: AVAudioSession.CategoryOptions = mixWithOthers ? [.mixWithOthers] : []
                try AVAudioSession.sharedInstance().setCategory(.playback, options: options)
                try AVAudioSession.sharedInstance().setActive(true)
                sharedPlayer?.play()
            }
            catch {
                HoundLogger.general.error("AudioManager.playSound: Encountered an error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - General Audio
    static func playAudio(audioPath: String, numberOfLoops: Int) {
        playSound(named: audioPath, volume: 1.0, mixWithOthers: true, numberOfLoops: numberOfLoops)
    }

    static func stopAudio() {
        DispatchQueue.global().async {
            shouldVibrate = false
            sharedPlayer?.stop()
        }
    }

    // MARK: - Silent Audio
    static func playSilenceAudio() {
        playSound(named: "silence", volume: 0, mixWithOthers: true, numberOfLoops: -1)
    }

    // MARK: - Loud Audio
    static func playLoudNotification() {
        guard UserConfiguration.isNotificationEnabled,
              UserConfiguration.isLoudNotificationEnabled,
              UIApplication.shared.applicationState == .background else { return }

        shouldVibrate = true
        func loopVibrate() {
            guard shouldVibrate else { return }
            AudioServicesPlayAlertSoundWithCompletion(SystemSoundID(kSystemSoundID_Vibrate)) {
                DispatchQueue.global().asyncAfter(deadline: .now() + 1.0, execute: loopVibrate)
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
