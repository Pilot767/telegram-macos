import XCTest
@testable import CurrencyFormat

final class CurrencyAmountTests: XCTestCase {
    func testTwoDigitPricesKeepEveryCent() {
        for cents in 1 ... 99_999 {
            let price = Double("\(cents / 100).\(cents % 100 < 10 ? "0" : "")\(cents % 100)")!
            XCTAssertEqual(smallestCurrencyUnits(price, decimalDigits: 2), Int64(cents))
        }
    }

    func testOtherDigitCounts() {
        XCTAssertEqual(smallestCurrencyUnits(1500, decimalDigits: 0), 1500)
        XCTAssertEqual(smallestCurrencyUnits(1.005, decimalDigits: 3), 1005)
        XCTAssertEqual(fractionalToCurrencyAmount(value: 0.3, currency: "TON"), 300_000_000)
        XCTAssertEqual(fractionalToCurrencyAmount(value: 25, currency: "XTR"), 25)
        XCTAssertEqual(smallestCurrencyUnits(-19.99, decimalDigits: 2), -1999)
    }

    func testUnrepresentableValuesAreRejected() {
        for value in [Double.nan, .infinity, -.infinity, Double(Int64.max), 1e300] {
            XCTAssertNil(smallestCurrencyUnits(value, decimalDigits: 2))
            XCTAssertNil(smallestCurrencyUnits(value, decimalDigits: 0))
        }
    }
}
