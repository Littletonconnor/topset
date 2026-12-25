import Contracts
import Foundation
import SwiftData

/// Programs made before a lift without its own rest followed the lifter's setting.
extension ProgramBook {
    public static let followsRestKey = "programs.follow-rest-setting"

    /// Once per phone: Topset used to write a rest on every lift of the
    /// programs made in it, so the lifter's setting never counted down. Takes
    /// those off as a new version, which can be undone like any change.
    public func followRestSetting(_ defaults: UserDefaults = .standard, at date: Date = .now) {
        guard !defaults.bool(forKey: Self.followsRestKey),
            let programs = Diagnostics.attempt({ try context.fetch(FetchDescriptor<Program>()) })
        else { return }
        var changed = 0
        for program in programs {
            guard let plan = Self.followingSetting(program) else { continue }
            let draft = VersionDraft(
                plan: plan, fromWeek: nil, summary: String(localized: "Rest follows your setting"))
            if writeVersion(draft, to: program, by: .you, at: date) != nil { changed += 1 }
        }
        // A write that didn't save stays pending: the next time Topset opens tries again.
        guard !context.hasChanges else { return }
        defaults.set(true, forKey: Self.followsRestKey)
        Diagnostics.note("programs follow the rest setting", area: "programs", ["count": .int(changed)])
    }

    /// The program's plan without the rests Topset wrote, or nil when it has
    /// none. A rest stays when an AI wrote the lift, when it changed after the
    /// lift was added, when it is a superset's, and in a program built on short rests.
    static func followingSetting(_ program: Program) -> ProgramSpec? {
        guard var plan = program.current?.plan,
            plan.days.contains(where: { $0.prescriptions.contains { $0.restSeconds != nil } })
        else { return nil }
        var firsts: [String: (rest: Int?, isOwn: Bool)] = [:]
        for version in program.versions.sorted(by: { $0.number < $1.number }) {
            for slot in version.plan.days.flatMap(\.prescriptions) where firsts[slot.slotKey] == nil {
                firsts[slot.slotKey] = (slot.restSeconds, version.authorName == Actor.you.name)
            }
        }
        var changed = false
        for day in plan.days.indices {
            for index in plan.days[day].prescriptions.indices {
                let slot = plan.days[day].prescriptions[index]
                guard slot.superset == nil, let rest = slot.restSeconds, let first = firsts[slot.slotKey],
                    first.isOwn, first.rest == rest
                else { continue }
                plan.days[day].prescriptions[index].restSeconds = nil
                changed = true
            }
        }
        guard changed, !ReadyProgram.restsAreItsOwn(plan.name) else { return nil }
        return plan
    }
}
