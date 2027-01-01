import CoreHaptics

/// Topset's own haptic patterns, for the three moments that earn more than
/// a system tap. Built in code with Core Haptics (Apple's framework for
/// custom vibrations): a transient event is one short tap, a continuous one
/// a sustained hum; intensity is strength and sharpness is how crisp it feels.
nonisolated enum CuePattern: Sendable {
    /// Two firm, sharp taps 140 ms apart, like a Watch timer.
    case restOver
    /// Three taps climbing in strength 90 ms apart, then a soft fading tail.
    case newBest
    /// A swell over 0.45 s that lands on one full tap.
    case workoutDone

    func pattern() throws -> CHHapticPattern {
        switch self {
        case .restOver:
            return try CHHapticPattern(events: [tap(at: 0, 1, 0.8), tap(at: 0.14, 1, 0.8)], parameters: [])
        case .newBest:
            let taps = [tap(at: 0, 0.55, 0.5), tap(at: 0.09, 0.75, 0.6), tap(at: 0.18, 1, 0.7)]
            let tail = hum(at: 0.3, duration: 0.6, 0.35, 0.3)
            let fade = CHHapticParameterCurve(
                parameterID: .hapticIntensityControl,
                controlPoints: [.init(relativeTime: 0.3, value: 1), .init(relativeTime: 0.9, value: 0)],
                relativeTime: 0)
            return try CHHapticPattern(events: taps + [tail], parameterCurves: [fade])
        case .workoutDone:
            let swell = CHHapticParameterCurve(
                parameterID: .hapticIntensityControl,
                controlPoints: [.init(relativeTime: 0, value: 0), .init(relativeTime: 0.45, value: 1)],
                relativeTime: 0)
            return try CHHapticPattern(
                events: [hum(at: 0, duration: 0.45, 0.7, 0.3), tap(at: 0.45, 1, 0.4)], parameterCurves: [swell])
        }
    }

    private func tap(at time: Double, _ intensity: Float, _ sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time)
    }

    private func hum(at time: Double, duration: Double, _ intensity: Float, _ sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time, duration: duration)
    }
}
