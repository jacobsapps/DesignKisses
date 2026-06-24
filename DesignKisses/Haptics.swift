//
//  Haptics.swift
//  DesignKisses
//

import CoreHaptics
import UIKit

final class Haptics {
    static let shared = Haptics()

    private var engine: CHHapticEngine?
    private var dragPlayer: CHHapticPatternPlayer?
    private let softTap = UIImpactFeedbackGenerator(style: .soft)
    private let firmTap = UIImpactFeedbackGenerator(style: .medium)

    private init() {
        softTap.prepare()
        firmTap.prepare()

        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        engine?.playsHapticsOnly = true
        engine?.isAutoShutdownEnabled = true
        engine?.resetHandler = { [weak self] in
            self?.dragPlayer = nil
            try? self?.engine?.start()
        }
    }

    func tap() {
        softTap.impactOccurred()
    }

    func playAHAP(_ name: String) {
        guard let engine, let url = Bundle.main.url(forResource: name, withExtension: "ahap") else {
            firmTap.impactOccurred()
            return
        }

        do {
            try engine.start()
            let pattern = try CHHapticPattern(contentsOf: url)
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            firmTap.impactOccurred()
        }
    }

    func beginDragHaptic() {
        guard let engine else { return }

        do {
            try engine.start()
            let player = try engine.makePlayer(with: Self.dragPattern())
            try player.sendParameters([.init(parameterID: .hapticIntensityControl, value: 0, relativeTime: 0)], atTime: 0)
            try player.start(atTime: CHHapticTimeImmediate)
            dragPlayer = player
        } catch {
            dragPlayer = nil
        }
    }

    func updateDragHaptic(progress: Float) {
        let p = min(1, max(0, progress))
        try? dragPlayer?.sendParameters([
            .init(parameterID: .hapticIntensityControl, value: 0.1 + 0.4 * p, relativeTime: 0),
            .init(parameterID: .hapticSharpnessControl, value: 0.2 + 0.8 * p, relativeTime: 0),
        ], atTime: 0)
    }

    func endDragHaptic(committed: Bool) {
        try? dragPlayer?.stop(atTime: CHHapticTimeImmediate)
        dragPlayer = nil
        (committed ? firmTap : softTap).impactOccurred(intensity: committed ? 0.9 : 0.6)
    }

    private static func dragPattern() throws -> CHHapticPattern {
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                .init(parameterID: .hapticIntensity, value: 1),
                .init(parameterID: .hapticSharpness, value: 1),
            ],
            relativeTime: 0,
            duration: 60
        )
        return try CHHapticPattern(events: [event], parameters: [])
    }
}
