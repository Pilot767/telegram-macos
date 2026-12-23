import SwiftSignalKit
import XCTest
@testable import WebAppUI

final class WebAppContactResultTests: XCTestCase {
    private func results(_ values: [Bool]) -> [Bool] {
        let share = Signal<Bool, NoError> { subscriber in
            for value in values { subscriber.putNext(value) }
            subscriber.putCompletion()
            return EmptyDisposable
        }
        var results: [Bool] = []
        _ = webAppContactResult(share).start(next: { results.append($0) })
        return results
    }

    func testEveryRequestGetsOneAnswer() {
        XCTAssertEqual(results([]), [false])
        XCTAssertEqual(results([false]), [false])
        XCTAssertEqual(results([true]), [true])
        XCTAssertEqual(results([false, true]), [true])
        XCTAssertEqual(results([true, true]), [true])
    }
}
