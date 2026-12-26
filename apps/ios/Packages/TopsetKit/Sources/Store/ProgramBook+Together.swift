import Contracts
import Foundation
import SwiftData

/// The same program with a friend: the link that sends it, starting from theirs, and stopping. Everyone has
/// their own copy, so nothing here changes a friend's.
extension ProgramBook {
    /// The link that sends a program to a friend, ready at once: the phone makes the code, and the server
    /// hears of it on the next pass.
    public func link(to program: Program, at date: Date = .now) -> URL {
        let code = program.linkCode ?? ULID.linkCode()
        if program.linkCode == nil {
            program.linkCode = code
            Outbox.enqueue(.putProgramLink, recordID: "\(program.id):\(code)", in: context, at: date)
            save()
            Diagnostics.note("program link made", area: "friends")
        }
        return Self.url(code: code)
    }

    /// "https://mcp.gettopset.app/p/7K3M9Q2X5V".
    static func url(code: String) -> URL {
        let api = Backend.production?.api ?? URL(filePath: "/")
        return api.appending(path: "p").appending(path: code)
    }

    /// Starts the lifter's own copy of a friend's program and runs it with them. It starts on the phone now;
    /// the friend hears once the program has gone up.
    /// - Parameters:
    ///   - plan: the program as the lifter saw it, with any lifts they swapped.
    ///   - code: the friend's link; nil starts it alone, as when four people run it together already.
    @discardableResult
    public func startTogether(
        _ plan: ProgramSpec, from shared: SharedProgramRecord, code: String?, startOn: Date
    ) -> Program {
        let date = Date.now
        keep(shared.exercises, usedIn: plan, at: date)
        let program = start(plan, startOn: startOn, at: date)
        if let code { Outbox.enqueue(.joinProgram, recordID: "\(program.id):\(code)", in: context, at: date) }
        save()
        Diagnostics.note("friend's program started", area: "friends", ["days": .int(plan.days.count)])
        return program
    }

    /// Stops running a program with friends: its link stops working and everyone leaves everyone's page. The
    /// program goes on.
    public func stopTogether(_ program: Program, at date: Date = .now) {
        program.linkCode = nil
        let waiting = Diagnostics.attempt { try context.fetch(FetchDescriptor<OutboxEntry>()) } ?? []
        for entry in waiting
        where [.putProgramLink, .joinProgram].contains(entry.kind) && entry.recordID.hasPrefix("\(program.id):") {
            context.delete(entry)
        }
        if let state = FriendsBook(context: context).state(), state.tab.together?.programID == program.id {
            var tab = state.tab
            tab.together = nil
            state.apply(tab, at: date)
        }
        Outbox.enqueue(.leaveProgram, recordID: program.id, in: context, at: date)
        save()
        Diagnostics.note("training together stopped", area: "friends")
    }

    /// Keeps the exercises a friend made that the lifter's copy uses, as their own.
    private func keep(_ records: [CustomExerciseRecord], usedIn plan: ProgramSpec, at date: Date) {
        let used = Set(plan.days.flatMap(\.prescriptions).map(\.exerciseID))
        let mine = Set((Diagnostics.attempt { try context.fetch(FetchDescriptor<CustomExercise>()) } ?? []).map(\.id))
        let added = records.filter { used.contains($0.id.rawValue) && !mine.contains($0.id.rawValue) }
            .compactMap { CustomExercise($0, at: date) }
        for exercise in added {
            context.insert(exercise)
            Outbox.enqueue(.putExercise, recordID: exercise.id, in: context, at: date)
        }
        Catalog.register(added.map(\.exercise))
    }
}

extension Catalog {
    /// Knows a friend's own exercises while their program is read, and says which it didn't know before.
    /// `unregister` forgets them when the lifter doesn't start it.
    public static func lend(_ records: [CustomExerciseRecord]) -> Set<String> {
        let lent = records.filter { exercise($0.id.rawValue) == nil }.compactMap { CustomExercise($0)?.exercise }
        register(lent)
        return Set(lent.map(\.id))
    }
}

extension Program {
    /// It has been sent to a friend from this phone.
    public var hasLink: Bool { linkCode != nil }
}
