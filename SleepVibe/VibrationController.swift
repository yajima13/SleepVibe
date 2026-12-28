import AudioToolbox
import CoreHaptics
import Foundation
import UIKit

enum SleepMode: String, CaseIterable, Identifiable {
    case utouto
    case suyasuya

    var id: String { rawValue }

    var title: String {
        switch self {
        case .utouto:
            return "うとうと"
        case .suyasuya:
            return "すやすや"
        }
    }

    var intervalSeconds: TimeInterval {
        switch self {
        case .utouto:
            return 15
        case .suyasuya:
            return 120
        }
    }

    var detail: String {
        switch self {
        case .utouto:
            return "15秒ごとに、約1秒間強く振動します"
        case .suyasuya:
            return "2分ごとに、約1秒間強く振動します"
        }
    }
}

@MainActor
final class VibrationController: ObservableObject {
    @Published private(set) var isRunning = false
    @Published private(set) var activeMode: SleepMode?
    @Published private(set) var remainingSeconds = 0
    @Published private(set) var nextVibrationInSeconds = 0
    @Published private(set) var vibrationCount = 0
    @Published private(set) var delayRemainingSeconds = 0
    @Published private(set) var statusMessage: String?

    private var runTask: Task<Void, Never>?
    private var hapticEngine: CHHapticEngine?
    private var hapticPlayer: CHHapticAdvancedPatternPlayer?

    var supportsCoreHaptics: Bool {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    func start(mode: SleepMode, durationSeconds: Int, delaySeconds: Int = 0) {
        guard durationSeconds > 0 else {
            statusMessage = "動作時間を1分以上に設定してください。"
            return
        }

        stopTaskOnly()

        activeMode = mode
        isRunning = true
        remainingSeconds = durationSeconds
        nextVibrationInSeconds = max(0, delaySeconds)
        vibrationCount = 0
        delayRemainingSeconds = max(0, delaySeconds)
        statusMessage = nil
        UIApplication.shared.isIdleTimerDisabled = true

        let startDate = Date().addingTimeInterval(TimeInterval(max(0, delaySeconds)))
        let endDate = startDate.addingTimeInterval(TimeInterval(durationSeconds))
        var nextVibrationDate = startDate

        runTask = Task { [weak self] in
            guard let self else { return }

            while !Task.isCancelled {
                let now = Date()

                if now >= endDate {
                    self.finish(message: "設定した時間が終わりました。")
                    return
                }

                if now >= nextVibrationDate {
                    self.playStrongVibration()
                    self.vibrationCount += 1

                    // If iOS suspended the app, skip missed vibrations instead
                    // of firing them all at once when the app resumes.
                    repeat {
                        nextVibrationDate = nextVibrationDate.addingTimeInterval(mode.intervalSeconds)
                    } while nextVibrationDate <= now
                }

                if now < startDate {
                    self.delayRemainingSeconds = Int(ceil(startDate.timeIntervalSince(now)))
                    self.remainingSeconds = durationSeconds
                } else {
                    self.delayRemainingSeconds = 0
                    self.remainingSeconds = max(0, Int(ceil(endDate.timeIntervalSince(now))))
                }
                self.nextVibrationInSeconds = max(
                    0,
                    Int(ceil(nextVibrationDate.timeIntervalSince(now)))
                )

                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    func stop() {
        guard isRunning else { return }
        stopTaskOnly()
        finish(message: "停止しました。")
    }

    func testVibration() {
        statusMessage = nil
        playStrongVibration()
    }

    func noteScenePhase(_ phase: ScenePhaseForController) {
        guard isRunning else { return }

        switch phase {
        case .active:
            statusMessage = nil
        case .inactive, .background:
            statusMessage = "画面ロック中や他アプリ表示中は、iOSの仕様で振動が止まる可能性があります。"
        }
    }

    private func stopTaskOnly() {
        runTask?.cancel()
        runTask = nil
    }

    private func finish(message: String) {
        isRunning = false
        activeMode = nil
        remainingSeconds = 0
        nextVibrationInSeconds = 0
        delayRemainingSeconds = 0
        statusMessage = message
        UIApplication.shared.isIdleTimerDisabled = false

        try? hapticPlayer?.stop(atTime: CHHapticTimeImmediate)
        hapticPlayer = nil
    }

    private func playStrongVibration() {
        guard supportsCoreHaptics else {
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
            return
        }

        do {
            let engine = try preparedHapticEngine()

            let intensity = CHHapticEventParameter(
                parameterID: .hapticIntensity,
                value: 1.0
            )
            let sharpness = CHHapticEventParameter(
                parameterID: .hapticSharpness,
                value: 0.65
            )
            let kickSharpness = CHHapticEventParameter(
                parameterID: .hapticSharpness,
                value: 1.0
            )

            let kick = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [intensity, kickSharpness],
                relativeTime: 0
            )
            let continuous = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [intensity, sharpness],
                relativeTime: 0,
                duration: 1.0
            )

            let pattern = try CHHapticPattern(
                events: [kick, continuous],
                parameters: []
            )
            let player = try engine.makeAdvancedPlayer(with: pattern)
            hapticPlayer = player
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            statusMessage = "Core Hapticsで振動できなかったため、標準の振動に切り替えました。"
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        }
    }

    private func preparedHapticEngine() throws -> CHHapticEngine {
        if let hapticEngine {
            try hapticEngine.start()
            return hapticEngine
        }

        let engine = try CHHapticEngine()
        engine.playsHapticsOnly = true
        engine.isAutoShutdownEnabled = false
        engine.stoppedHandler = { [weak self] _ in
            Task { @MainActor in
                self?.hapticEngine = nil
                self?.hapticPlayer = nil
            }
        }
        engine.resetHandler = { [weak self] in
            Task { @MainActor in
                guard let engine = self?.hapticEngine else { return }
                try? engine.start()
            }
        }

        try engine.start()
        hapticEngine = engine
        return engine
    }
}

enum ScenePhaseForController {
    case active
    case inactive
    case background
}
