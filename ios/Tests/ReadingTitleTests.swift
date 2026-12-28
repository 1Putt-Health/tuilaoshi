import XCTest
@testable import TuiLaoShi

final class ReadingTitleTests: XCTestCase {
    private func parts(_ title: String) -> [String?] {
        let p = ReadingItem(id: "", title: title, tag: "").titleParts
        return [p.heading, p.english]
    }

    func testATitleSplitsIntoItsChineseAndItsEnglish() {
        XCTAssertEqual(parts("在餐厅 At the Restaurant"), ["在餐厅", "At the Restaurant"])
    }

    func testATitleInOneLanguageIsAllHeading() {
        XCTAssertEqual(parts("第3回 石猴出世"), ["第3回 石猴出世", nil])
        XCTAssertEqual(parts("Weekend Plans"), ["Weekend Plans", nil])
        XCTAssertEqual(parts("看T恤"), ["看T恤", nil])
        XCTAssertEqual(parts(""), ["", nil])
    }
}
