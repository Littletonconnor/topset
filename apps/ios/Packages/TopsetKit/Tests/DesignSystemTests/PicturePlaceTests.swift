import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The part of a picture nothing covers")
struct PicturePlaceTests {
    @Test("a card keeps all of it, or what is under its words, and a screen what is between the words and the panel")
    func room() {
        let size = CGSize(width: 400, height: 800)
        let card = PictureRoom(size, place: .card)
        #expect(card.isCard && card.top == 0 && card.foot == 800)
        let words = PictureRoom(size, place: .underWords(height: 300))
        #expect(words.isCard && words.top == 500 && words.foot == 800 && words.down(0.5) == 650)
        let screen = PictureRoom(size, place: .screen(covered: 250, words: 150))
        #expect(!screen.isCard && screen.top == 150 && screen.foot == 550)
    }

    @Test("words and a panel that would cover it all leave room for the picture")
    func least() {
        let room = PictureRoom(CGSize(width: 400, height: 700), place: .screen(covered: 600, words: 500))
        #expect(room.foot == 350 && room.height >= 190)
    }
}
