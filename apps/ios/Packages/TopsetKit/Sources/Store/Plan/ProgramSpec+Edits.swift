import Contracts

/// Why an edit could not be applied to a plan.
public enum PlanEditError: Error, Equatable, Sendable {
    case noSuchDay(String)
    case noSuchSlot(String)
    /// A reorder must name every slot in the day exactly once.
    case reorderMismatch(String)
    /// Days hold 1 to 15 exercises and a program 1 to 7 days.
    case outOfLimits
}

extension ProgramSpec {
    /// The plan with every op applied in order, as accepting a change does.
    public func applying(_ ops: [ChangeOp]) throws(PlanEditError) -> ProgramSpec {
        var plan = self
        for op in ops { try plan.apply(op) }
        if plan.schedule == .anyDays { plan.clearWeekdays() }
        return plan
    }

    /// Where a slot lives: its day's index and its index in that day.
    public func locate(_ slotKey: String) -> (day: Int, slot: Int)? {
        for (dayIndex, day) in days.enumerated() {
            if let slotIndex = day.prescriptions.firstIndex(where: { $0.slotKey == slotKey }) {
                return (dayIndex, slotIndex)
            }
        }
        return nil
    }

    public func prescription(_ slotKey: String) -> Prescription? {
        locate(slotKey).map { days[$0.day].prescriptions[$0.slot] }
    }

    public mutating func apply(_ op: ChangeOp) throws(PlanEditError) {
        switch op {
        case .swapExercise, .updatePrescription, .addExercise, .removeExercise, .reorder:
            try applyToExercises(op)
        case .updateDay, .addDay, .removeDay, .setDeload, .setWeeks, .setProgression, .setSchedule:
            try applyToDays(op)
        }
    }

    /// The ops that change the exercises inside one day.
    private mutating func applyToExercises(_ op: ChangeOp) throws(PlanEditError) {
        switch op {
        case .swapExercise(let slotKey, let exerciseID, let with):
            let at = try slot(slotKey)
            var prescription = days[at.day].prescriptions[at.slot]
            prescription.exerciseID = exerciseID
            if let with { prescription = with.applied(to: prescription) }
            days[at.day].prescriptions[at.slot] = prescription
        case .updatePrescription(let slotKey, let patch):
            let at = try slot(slotKey)
            days[at.day].prescriptions[at.slot] = patch.applied(to: days[at.day].prescriptions[at.slot])
        case .addExercise(let dayKey, let afterSlotKey, let prescription):
            let dayIndex = try day(dayKey)
            guard days[dayIndex].prescriptions.count < 15 else { throw .outOfLimits }
            var added = prescription
            if added.slotKey.isEmpty || locate(added.slotKey) != nil {
                added.slotKey = PlanKeys.nextSlotKey(dayKey: dayKey, taken: PlanKeys.slotKeys(of: days))
            }
            var position = 0
            if let afterSlotKey {
                guard let after = days[dayIndex].prescriptions.firstIndex(where: { $0.slotKey == afterSlotKey })
                else { throw .noSuchSlot(afterSlotKey) }
                position = after + 1
            }
            days[dayIndex].prescriptions.insert(added, at: position)
        case .removeExercise(let slotKey):
            let at = try slot(slotKey)
            guard days[at.day].prescriptions.count > 1 else { throw .outOfLimits }
            days[at.day].prescriptions.remove(at: at.slot)
        case .reorder(let dayKey, let slotKeys):
            let dayIndex = try day(dayKey)
            let current = days[dayIndex].prescriptions
            guard slotKeys.count == current.count, Set(slotKeys) == Set(current.map(\.slotKey)) else {
                throw .reorderMismatch(dayKey)
            }
            days[dayIndex].prescriptions = slotKeys.compactMap { key in current.first { $0.slotKey == key } }
        case .updateDay, .addDay, .removeDay, .setDeload, .setWeeks, .setProgression, .setSchedule:
            try applyToDays(op)
        }
    }

    /// The ops that change the days or the program as a whole.
    private mutating func applyToDays(_ op: ChangeOp) throws(PlanEditError) {
        switch op {
        case .updateDay(let dayKey, let name, let weekday):
            let dayIndex = try day(dayKey)
            if let name { days[dayIndex].name = name }
            if let weekday { days[dayIndex].weekday = weekday }
        case .addDay(let added):
            guard days.count < 7 else { throw .outOfLimits }
            days += PlanKeys.assigningKeys([added], keeping: days)
        case .removeDay(let dayKey):
            let dayIndex = try day(dayKey)
            guard days.count > 1 else { throw .outOfLimits }
            days.remove(at: dayIndex)
        case .setDeload(let deload):
            self.deload = deload
        case .setWeeks(let weeks):
            guard (1...26).contains(weeks) else { throw .outOfLimits }
            self.weeks = weeks
        case .setProgression(let progression):
            self.progression = progression
        case .setSchedule(let schedule):
            self.schedule = schedule
            if schedule == .anyDays { clearWeekdays() }
        case .swapExercise, .updatePrescription, .addExercise, .removeExercise, .reorder:
            try applyToExercises(op)
        }
    }

    /// A program on any days keeps no weekdays.
    public mutating func clearWeekdays() {
        for index in days.indices { days[index].weekday = nil }
    }

    private func day(_ key: String) throws(PlanEditError) -> Int {
        guard let index = days.firstIndex(where: { $0.dayKey == key }) else { throw .noSuchDay(key) }
        return index
    }

    private func slot(_ key: String) throws(PlanEditError) -> (day: Int, slot: Int) {
        guard let at = locate(key) else { throw .noSuchSlot(key) }
        return at
    }
}
