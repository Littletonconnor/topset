import Testing

@testable import Contracts

@Suite("What friends are called")
struct FriendNamesTests {
    private let names = FriendNames(["Riley Chen", "Riley Cooper", "Riley Novak", "Alex Kim", "Sam", "Sam Ortiz"])

    @Test("a first name nobody shares is enough")
    func first() {
        #expect(names.short("Alex Kim") == "Alex")
        #expect(names.short("Jordan Lee") == "Jordan")
    }

    @Test("two friends with one first name show the initial of the last, or the whole name when that is shared too")
    func shared() {
        #expect(names.short("Riley Novak") == "Riley N.")
        #expect(names.short("Riley Chen") == "Riley Chen")
        #expect(names.short("Riley Cooper") == "Riley Cooper")
    }

    @Test("someone who isn't a friend yet is told apart from the friend with their first name")
    func stranger() { #expect(names.short("Alex Park") == "Alex P.") }

    @Test("a friend who goes by one name keeps it")
    func single() {
        #expect(names.short("Sam") == "Sam")
        #expect(names.short("Sam Ortiz") == "Sam O.")
    }

    @Test("the same person twice is one person")
    func twice() { #expect(FriendNames(["Riley Chen", "Riley Chen"]).short("Riley Chen") == "Riley") }
}
