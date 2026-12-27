import Foundation

/// How fast the treadmill's belt has been going lately, and how fast the feet
/// turned over on it: the last minute or so of steps the phone felt.
struct BeltPace: Sendable {
    /// The seconds the averages look back over.
    static let window = 60.0
    /// Felt for this long before it is trusted.
    static let enough = 15.0

    private var metres = 0.0
    private var seconds = 0.0
    private var steps = 0.0
    private var stepSeconds = 0.0

    /// Metres a second, nil until there is enough to say.
    var speed: Double? { seconds >= Self.enough && metres > 0 ? metres / seconds : nil }

    /// A cadence under this over a gap means steps went unfelt: well under the
    /// lifter's own, and slower than anyone walks a moving belt.
    var fewestSteps: Double {
        guard stepSeconds >= Self.enough else { return 60 }
        return min(steps / stepSeconds * 60 * 0.65, 70)
    }

    mutating func add(steps taken: Int, metres ground: Double, seconds span: Double) {
        metres += ground
        seconds += span
        steps += Double(taken)
        stepSeconds += span
        if seconds > Self.window {
            let fade = Self.window / seconds
            metres *= fade
            seconds *= fade
        }
        if stepSeconds > Self.window {
            let fade = Self.window / stepSeconds
            steps *= fade
            stepSeconds *= fade
        }
    }

    mutating func scale(by ratio: Double) { metres *= ratio }

    /// The speed the treadmill's own display works out to.
    mutating func set(speed: Double) {
        metres = speed * Self.window
        seconds = Self.window
    }
}

/// Steps the phone felt without a gap, and the ground they made: what a
/// treadmill's own distance can teach the stride from.
struct FeltSteps: Sendable {
    var steps = 0
    var seconds = 0.0
    var metres = 0.0
}

/// A treadmill's distance: steps while the phone feels them, the belt's pace while it doesn't.
struct TreadmillGround: Sendable {
    var pace = BeltPace()
    var felt = FeltSteps()
    /// Readings still too short a stretch to judge.
    var bunch: StepBunch?
    /// Time with too few steps felt, whose ground waits for the belt's pace.
    var owed: [ClosedRange<Double>] = []
    /// Metres already added at the belt's pace since the last reading with steps.
    var filled = 0.0
    /// How much further each step goes than the stride says, from the distance the lifter typed.
    var scale = 1.0
    /// The last distance typed from the treadmill's display, nil when none was.
    var typed: Double?
    /// The belt's speed as the lifter set it: from then on it is the distance, and steps are only counted.
    var set: BeltSpeed?
    /// Some ground went uncounted: a gap too long to fill, or one before the pace was known.
    /// A typed distance then says nothing about the stride.
    var lost = false
}

// A treadmill's belt keeps moving when the phone stops feeling steps (set down
// on the treadmill, or held still in a hand), so the distance does too.
extension RunTrack {
    /// No steps for this long is a gap; they normally arrive every few seconds.
    static let gapAfter = 10.0
    /// Without steps for longer than this, the lifter may have stepped off.
    static let longestGap = 300.0
    /// A typed distance further than this from the steps' own says steps went missing, not that the stride is off.
    static let believable = 0.5...2.0
    /// Ground needed before a typed distance can judge the stride: the display's last digit is about 16 m.
    static let enoughToJudge = 80.0

    /// Adds a pedometer reading on a treadmill. `date`'s total less the last
    /// one is measured by the stride; a gap with too few steps goes at the
    /// belt's pace. What was already filled in is not added twice.
    mutating func addTreadmill(steps total: Int, phoneMetres: Double?, stride: StepStride, at date: Date) {
        let now = StepMark(steps: total, at: offset(date), phoneMetres: phoneMetres, trackMetres: metres)
        let last = lastStep ?? StepMark(steps: 0, at: 0, phoneMetres: 0, trackMetres: 0)
        guard !isPaused else {
            lastStep = now
            belt.filled = 0
            return
        }
        let taken = total - last.steps
        if belt.set != nil {
            if taken > 0 {
                steps += taken
                lastStepAt = date
            }
            lastStep = now
            return
        }
        // Nothing new: the gap goes on from the last real step.
        guard taken > 0 else { return }
        let span = now.at - last.at
        guard span > 0 else {
            lastStep = now
            return
        }
        let cadence = Double(taken) / span * 60
        var ground = stepMetres(taken, cadence, stride, phone: phoneGain(last, now)) * belt.scale
        if span >= Self.gapAfter, cadence < belt.pace.fewestSteps {
            noteLost(span)
            closeBunch()
            if let atPace = gapMetres(span) {
                ground = max(ground, atPace)
            } else {
                belt.owed.append(last.at...now.at)
            }
        } else if span >= Self.gapAfter {
            closeBunch()
            feel(steps: taken, metres: ground, seconds: span)
        } else {
            gather(steps: taken, metres: ground, from: last.at, to: now.at)
        }
        steps += taken
        lastStepAt = date
        addGround(ground, from: last.at, to: now.at)
        settleOwed()
        belt.filled = 0
        lastStep = StepMark(steps: total, at: now.at, phoneMetres: phoneMetres, trackMetres: metres)
    }

    /// Time passes with no steps: past `gapAfter` the distance goes on at the belt's pace.
    mutating func keepPace(at date: Date) {
        guard stride != nil, !isPaused else { return }
        guard belt.set == nil else {
            rollBelt(to: date)
            return
        }
        let from = lastStep?.at ?? 0
        let now = offset(date)
        noteLost(now - from)
        guard now - from >= Self.gapAfter, let ground = gapMetres(now - from) else { return }
        let added = addGround(ground, from: from, to: now)
        belt.filled += added
    }

    /// Whether the distance goes on without steps at `date`.
    func keepsPace(at date: Date) -> Bool {
        if belt.set != nil { return true }
        guard belt.pace.speed != nil else { return false }
        return belt.typed != nil || offset(date) - (lastStep?.at ?? 0) <= Self.longestGap
    }

    /// The treadmill's display says `typed` metres at `date`: the distance so
    /// far becomes that, and what follows is measured to match.
    mutating func setTreadmill(metres typed: Double, at date: Date) {
        guard stride != nil, typed > 0 else { return }
        // Moving time, which stands still while paused.
        let now = seconds(at: date)
        guard now > 0 else { return }
        rollBelt(to: date)
        let before = belt.typed ?? 0
        let counted = metres - before
        let ratio = counted > 0 ? (typed - before) / counted : 0
        if belt.set != nil {
            // The speed set stands; only the ground so far changes.
        } else if !belt.lost, counted >= Self.enoughToJudge, Self.believable.contains(ratio) {
            belt.scale = min(max(belt.scale * ratio, Self.believable.lowerBound), Self.believable.upperBound)
            belt.pace.scale(by: ratio)
            belt.felt.metres *= ratio
        } else if belt.pace.speed == nil || counted >= Self.enoughToJudge {
            belt.pace.set(speed: typed / now)
        }
        if metres > 0 {
            rescale(to: typed)
        } else {
            add(RunSplitter.Distance(start: 0, end: now, metres: typed))
        }
        belt.typed = typed
        belt.filled = 0
        // Everything up to now is in the typed distance.
        belt.owed = []
        belt.bunch = nil
        if lastStep == nil { lastStep = StepMark(steps: 0, at: now, phoneMetres: 0, trackMetres: typed) }
        lastStep?.at = now
    }

    /// What this treadmill run says about the stride once its display read
    /// `metres` (nil: what was typed along the way). Only steps the phone felt
    /// count, so a gap can't make each one look longer.
    public func treadmillStretch(for display: Double? = nil) -> StepStride.Stretch? {
        guard stride != nil, belt.set == nil, !belt.lost, metres > 0, display != nil || belt.typed != nil else {
            return nil
        }
        let ratio = (display ?? metres) / metres
        let felt = belt.felt
        guard Self.believable.contains(ratio), felt.metres >= Self.enoughToJudge, felt.seconds > 0 else { return nil }
        return StepStride.Stretch(
            stepsPerMinute: Double(felt.steps) / felt.seconds * 60,
            metresPerStep: felt.metres * ratio / Double(felt.steps))
    }

    /// Marks a gap of `span` seconds whose ground can't all be filled in.
    private mutating func noteLost(_ span: Double) {
        guard belt.typed == nil else { return }
        if span > Self.longestGap || (span > Self.quietAfter && belt.pace.speed == nil) { belt.lost = true }
    }

    /// The ground a gap of `span` seconds covers at the belt's pace, nil before that is known.
    private func gapMetres(_ span: Double) -> Double? {
        belt.pace.speed.map { $0 * (belt.typed == nil ? min(span, Self.longestGap) : span) }
    }

    /// Adds the part of `ground` not filled in yet, over the time since the last sample. Returns what it added.
    @discardableResult
    mutating func addGround(_ ground: Double, from: Double, to now: Double) -> Double {
        let left = ground - belt.filled
        let start = max(from, belt.filled > 0 ? samples.last?.end ?? from : from)
        guard left > 0, now > start else { return 0 }
        add(RunSplitter.Distance(start: start, end: now, metres: left))
        return left
    }

    /// The phone's own distance until the lifter's stride is learned, then the learned stride at this cadence.
    private func stepMetres(_ taken: Int, _ cadence: Double, _ stride: StepStride, phone: Double?) -> Double {
        if !stride.isLearned, let phone { return phone }
        return Double(taken) * stride.metresPerStep(at: cadence)
    }

    /// The phone's own distance between two readings, when it gave one.
    private func phoneGain(_ last: StepMark, _ now: StepMark) -> Double? {
        guard let before = last.phoneMetres, let after = now.phoneMetres, after > before else { return nil }
        return after - before
    }
}
