import Foundation
import Testing
@testable import TuiLaoShi

/// The chapter's files as its page asks for them.
@MainActor
struct ChapterFilesTests {
    private func folder() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("0123456789".utf8).write(to: dir.appending(path: "clip.mp4"))
        try Data("let a".utf8).write(to: dir.appending(path: "game.js"))
        return dir
    }

    private func url(_ path: String) throws -> URL { try #require(URL(string: "tuilaoshi-chapter://chapter/\(path)")) }

    @Test func aWholeFileWithItsType() throws {
        let files = ChapterFiles(folder: try folder())
        let answer = try #require(files.answer(try url("game.js?v=2"), range: nil))
        #expect(answer.response.statusCode == 200)
        #expect(answer.response.value(forHTTPHeaderField: "Content-Type")?.contains("javascript") == true)
        #expect(answer.data == Data("let a".utf8))
    }

    @Test func aPartOfAClip() throws {
        let files = ChapterFiles(folder: try folder())
        let answer = try #require(files.answer(try url("clip.mp4"), range: "bytes=2-4"))
        #expect(answer.response.statusCode == 206)
        #expect(answer.response.value(forHTTPHeaderField: "Content-Range") == "bytes 2-4/10")
        #expect(answer.data == Data("234".utf8))
    }

    @Test func rangesOpenAtEitherEnd() {
        #expect(ChapterFiles.bytes("bytes=7-", of: 10) == 7..<10)
        #expect(ChapterFiles.bytes("bytes=-3", of: 10) == 7..<10)
        #expect(ChapterFiles.bytes("bytes=0-99", of: 10) == 0..<10)
        #expect(ChapterFiles.bytes("bytes=10-", of: 10) == nil)
        #expect(ChapterFiles.bytes("items=0-1", of: 10) == nil)
    }

    @Test func nothingOutsideTheFolder() throws {
        let files = ChapterFiles(folder: try folder())
        #expect(files.answer(try url("missing.js"), range: nil) == nil)
        #expect(files.answer(try url("%2e%2e/%2e%2e/etc/hosts"), range: nil) == nil)
    }

    @Test func modulesAndStylesHaveTheTypesABrowserAsksFor() {
        #expect(ChapterFiles.type("js") == "text/javascript")
        #expect(ChapterFiles.type("css") == "text/css")
        #expect(ChapterFiles.type("mp4") == "video/mp4")
        #expect(ChapterFiles.type("ktx2") != "")
    }

    @Test func savesLastAndOnlyTheGamesOwn() {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)/game-saves.json")
        let saves = GameSaves(file: file)
        #expect(saves.all.isEmpty)
        saves.keep("jw-p1", #"{"name":["小明",1]}"#)
        saves.keep("other", "x")
        #expect(GameSaves(file: file).all == ["jw-p1": #"{"name":["小明",1]}"#])
    }

    @Test func aSaveGoesIntoThePageAsText() {
        let script = ChapterPage.saves(["jw-p1": #"a"b\c</script>"#])
        #expect(script.contains(#""jw-p1":"a\"b\\c<\/script>""#))
    }

    @Test func theLicencesAreInTheApp() {
        #expect(LicencesView.texts.count > 20)
        #expect(LicencesView.texts.contains { $0.contains("Arphic Public License") || $0.contains("ARPHIC PUBLIC LICENSE") })
    }
}
