import XCTest

/// What a lifter sets up is kept with the account, and a friend's link works before there is one.
extension LifterChecksTests {
    /// Alex sets a weight goal, a cardio target and a photo, signs out and signs in.
    @MainActor func signOutAndIn(_ phone: MonthPhone) {
        guard phone.signOut() else { return }
        if let left = phone.onPhone(), left.workouts > 0 {
            phone.problem("\(left.workouts) workouts stayed after signing out", keeping: "left-behind")
        }
        guard phone.signIn(as: "alex@example.com") else { return }
        phone.waitForAll(of: "alex")
        phone.goTo("Today")
        setWeightGoal(phone)
        setCardioTarget(phone)
        choosePhoto(phone)
        guard phone.signOut(), phone.signIn(as: "alex@example.com") else { return }
        phone.waitForAll(of: "alex")
        phone.goTo("Today")
        // What isn't training follows the workouts.
        Launch.settle(15)
        phone.keepPage("alex-back")
        openBody(phone)
        if phone.find({ $0.label.hasPrefix("Change your goal") }) == nil {
            phone.problem("the weight goal didn’t come back", keeping: "no-weight-goal")
        }
        leavePage(phone)
        phone.goTo("Train")
        phone.scrollUp()
        if phone.find({ $0.label.contains("min to go") }) == nil {
            phone.problem("the cardio target didn’t come back", keeping: "no-cardio-target")
        }
        phone.scrollUp()
        phone.openAccount()
        phone.keep("photo-back")
        if phone.look().button("Change photo") == nil {
            phone.problem("the photo didn’t come back", keeping: "no-photo")
        }
        leavePage(phone)
        if phone.onPhone()?.programs?.contains(.init(name: "Upper/Lower Hypertrophy", status: "active")) != true {
            phone.problem("Alex’s program isn’t running", keeping: "no-program")
        }
    }

    @MainActor private func openBody(_ phone: MonthPhone) {
        phone.goTo("You")
        phone.scrollUp()
        guard let row = phone.find({ $0.label.hasPrefix("Body") }) else {
            return phone.problem("You has no Body row", keeping: "no-body-row")
        }
        phone.press(row)
    }

    @MainActor private func setWeightGoal(_ phone: MonthPhone) {
        openBody(phone)
        phone.keep("body")
        guard phone.tap("Gain, hold or lose", within: 5) else { return }
        Launch.settle(1)
        phone.tap("Hold", within: 3)
        phone.keep("weight-goal")
        phone.tap("Hold my weight", within: 3)
        Launch.settle(1.5)
        phone.keep("weight-goal-set")
        leavePage(phone)
    }

    @MainActor private func setCardioTarget(_ phone: MonthPhone) {
        phone.goTo("Train")
        guard let row = phone.find({ $0.label.hasPrefix("Set a weekly target") }) else {
            return phone.problem("Train offers no weekly target", keeping: "no-target-row")
        }
        phone.press(row)
        phone.tap("Set target")
        Launch.settle(1)
        phone.keep("cardio-target-set")
        phone.scrollUp()
    }

    /// The first picture in the simulator's own library. iOS draws the picker, and it takes a while to load; the
    /// page under it has a small picture called Photo too, so only one as large as the picker's counts.
    @MainActor private func choosePhoto(_ phone: MonthPhone) {
        phone.openAccount()
        guard phone.tap("Choose photo") else { return }
        let pictures = phone.app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo'"))
        let end = Date().addingTimeInterval(40)
        var picture: CGRect?
        repeat {
            Launch.settle(1)
            picture = pictures.allElementsBoundByIndex.map(\.frame).first { $0.width > 90 && $0.height > 90 }
        } while picture == nil && Date() < end
        phone.keep("photos")
        if let picture {
            phone.tap(at: CGPoint(x: picture.midX, y: picture.midY))
        } else {
            phone.problem("iOS showed no pictures to pick", keeping: "no-pictures")
            phone.tap("Cancel", within: 2, optional: true)
        }
        _ = phone.waitFor("Change photo")
        phone.keep("photo-set")
        leavePage(phone)
    }

    /// Back from a page of You.
    @MainActor private func leavePage(_ phone: MonthPhone) {
        // iOS names it after the page before, and that is also a tab's name.
        let screen = phone.look()
        let back = screen.nodes.first { $0.kind == .button && screen.isInTitleBar($0) && $0.frame.minX < 40 }
        if let back { phone.tap(at: back.point) }
        Launch.settle(0.8)
    }

    /// Riley's link, opened by someone with no account yet, on an empty phone.
    @MainActor func friendsLink(_ phone: MonthPhone) {
        let link = phone.server("link riley")
        guard let code = link.firstMatch(of: /"code":"([^"]+)"/)?.1, let url = URL(string: "topset://friends/\(code)")
        else { return phone.problem("Riley has no link: \(link)", keeping: "no-link") }
        phone.leave()
        phone.app.terminate()
        phone.launch(fresh: true)
        guard phone.waitFor("Continue with email") else { return }
        XCUIDevice.shared.system.open(url)
        phone.answerSystem(["Open"])
        Launch.settle(2)
        guard phone.signIn(as: "casey@example.com") else { return }
        guard phone.waitFor("Add Riley as a friend", within: 40) else { return }
        phone.keep("invite")
        phone.tap("Add Riley")
        Launch.settle(1.5)
        // Casey has no name yet, and Riley would see none.
        if phone.look().says("your first name") {
            phone.enter("Casey")
            phone.keep("first-name")
            phone.tap("Add Riley")
        }
        Launch.settle(4)
        phone.keepPage("friends")
        let friends = phone.server("friends riley")
        phone.log("Riley’s friends: \(friends)")
        if !friends.contains("\"name\"") { phone.problem("Riley has no new friend", keeping: "not-friends") }
    }
}
