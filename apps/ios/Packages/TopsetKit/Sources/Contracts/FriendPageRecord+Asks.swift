extension FriendPageRecord {
    /// The page with these people shown as asked, wherever they could still be.
    public func asking(_ ids: Set<String>) -> FriendPageRecord {
        var page = self
        page.friends = friends?.map { person in
            guard person.standing == .stranger, ids.contains(person.athleteID) else { return person }
            var asked = person
            asked.standing = .asked
            return asked
        }
        return page
    }
}
