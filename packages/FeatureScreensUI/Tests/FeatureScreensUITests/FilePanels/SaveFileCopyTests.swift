import Foundation
import XCTest
@testable import FeatureScreensUI

final class SaveFileCopyTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: directory)
    }

    private func file(_ name: String, _ text: String? = nil) throws -> URL {
        let url = directory.appendingPathComponent(name)
        if let text { try Data(text.utf8).write(to: url) }
        return url
    }

    func testSavesToNewAndExistingFiles() throws {
        let source = try file("source", "new")
        for destination in [try file("missing"), try file("existing", "old")] {
            XCTAssertTrue(saveFileCopy(source.path, to: destination.path))
            XCTAssertEqual(try String(contentsOf: destination, encoding: .utf8), "new")
        }
        XCTAssertEqual(try String(contentsOf: source, encoding: .utf8), "new")
    }

    func testFailedCopyIsReportedAndKeepsTheExistingFile() throws {
        let source = try file("unavailable")
        let existing = try file("existing", "old"), missing = try file("missing")
        XCTAssertFalse(saveFileCopy(source.path, to: existing.path))
        XCTAssertEqual(try String(contentsOf: existing, encoding: .utf8), "old")
        XCTAssertFalse(saveFileCopy(source.path, to: missing.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: missing.path))
    }
}
