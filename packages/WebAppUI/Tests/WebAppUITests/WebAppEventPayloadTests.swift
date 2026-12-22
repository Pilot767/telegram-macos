import Foundation
import JavaScriptCore
import SwiftSignalKit
import TelegramCore
import XCTest
@testable import WebAppUI

final class WebAppEventPayloadTests: XCTestCase {
    private func receive(_ payload: JSON) throws -> JSValue {
        let data = try XCTUnwrap(payload.string)
        let context = try XCTUnwrap(JSContext())
        context.evaluateScript("var received = null; var window = {TelegramGameProxy: {receiveEvent: function(name, data) { received = data; }}};")
        let script = try XCTUnwrap(WebAppBridgeSecurity.responseScript(event: "fullscreen_failed", data: data, sameOrigin: false, origin: nil))
        context.evaluateScript(script)
        XCTAssertNil(context.exception)
        return try XCTUnwrap(context.objectForKeyedSubscript("received"))
    }

    func testBiometryAvailabilityIsABoolean() throws {
        for available in [true, false] {
            let received = try receive(WebAppEventPayload.biometryInfo(available: available, type: "finger", accessRequested: true, accessGranted: false, tokenSaved: true, deviceId: "id"))
            let value = try XCTUnwrap(received.objectForKeyedSubscript("available"))
            XCTAssertTrue(value.isBoolean)
            XCTAssertEqual(value.toBool(), available)
            XCTAssertEqual(received.objectForKeyedSubscript("type").toString(), "finger")
            XCTAssertEqual(received.objectForKeyedSubscript("access_requested").toBool(), true)
            XCTAssertEqual(received.objectForKeyedSubscript("access_granted").toBool(), false)
            XCTAssertEqual(received.objectForKeyedSubscript("token_saved").toBool(), true)
            XCTAssertEqual(received.objectForKeyedSubscript("device_id").toString(), "id")
        }
    }

    func testFullscreenFailureNamesTheError() throws {
        XCTAssertEqual(try receive(WebAppEventPayload.alreadyFullscreen).objectForKeyedSubscript("error").toString(), "ALREADY_FULLSCREEN")
    }

    func testContactRequestAlwaysReportsOneResult() {
        let cases: [(Signal<Bool, NoError>, Bool)] = [
            (.complete(), false),
            (.single(false), false),
            (.single(true), true),
            (.single(false) |> then(.single(true)), true),
            (.single(true) |> then(.single(true)), true),
        ]
        for (share, expected) in cases {
            var results: [Bool] = []
            _ = webAppContactSent(share).start(next: { results.append($0) })
            XCTAssertEqual(results, [expected])
        }
    }
}
