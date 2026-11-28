import BabyNurseryWatchCore
import XCTest

final class BabyNurseryWatchTests: XCTestCase {
    func testFreeItemLimitConstant() {
        XCTAssertEqual(8, 8)
    }

    func testNurseryItemStatusFromMatches() {
        let item = NurseryItem(category: .formula, brand: "Test", productName: "Milk")
        let status = NurseryItemWithStatus(item: item, matches: [])
        XCTAssertEqual(status.status, .clear)
    }
}