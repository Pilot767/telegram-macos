import pathlib, re, shutil, sys, textwrap

before, links, mini, signals, out = map(pathlib.Path, sys.argv[1:])
parsing = "packages/TelegramLinks/Sources/TelegramLinks/LinkParsing.swift"


def cut(text, start):
    lines = text.splitlines()
    first = [i for i, line in enumerate(lines) if line.startswith(start)]
    assert len(first) == 1, (start, first)
    last = first[0]
    if lines[last].endswith("{"):
        while lines[last] != "}":
            last += 1
    return "\n".join(lines[first[0]:last + 1]).removeprefix("private ")


def target(name, text):
    folder = out / "Sources" / name
    folder.mkdir(parents=True)
    (folder / f"{name}.swift").write_text(text)


for name, root in (("LinksBefore", before), ("LinksAfter", links)):
    text = (root / parsing).read_text()
    parts = [cut(text, s) for s in ("private func parsePollOption(",)]
    target(name, "import Foundation\n\n" + "\n\n".join(parts) + "\n")

shutil.copytree(signals, out / "Sources/SwiftSignalKit")
(out / "Sources/WebAppUI").mkdir()
shutil.copy(mini / "packages/WebAppUI/Sources/WebAppUI/WebAppContactResult.swift", out / "Sources/WebAppUI/")
(out / "Tests/WebAppUITests").mkdir(parents=True)
shutil.copy(mini / "packages/WebAppUI/Tests/WebAppUITests/WebAppContactResultTests.swift", out / "Tests/WebAppUITests/")
(out / "Tests/LinksTests").mkdir()
(out / "Tests/LinksTests/LinksTests.swift").write_text(textwrap.dedent('''\
    import Foundation
    import XCTest
    @testable import LinksAfter
    @testable import LinksBefore

    final class LinksTests: XCTestCase {
        private let option = Data("~~~???".utf8)

        func testBeforeTheChange() {
            XCTAssertNil(LinksBefore.parsePollOption("fn5-Pz8_"))
        }

        func testPollOptionsAcceptBothAlphabets() {
            XCTAssertEqual(LinksAfter.parsePollOption("fn5-Pz8_"), option)
            XCTAssertEqual(LinksAfter.parsePollOption("fn5+Pz8/"), option)
            XCTAssertEqual(LinksAfter.parsePollOption("fn4"), Data("~~".utf8))
            XCTAssertEqual(LinksAfter.parsePollOption("AQ"), Data([1]))
            XCTAssertNil(LinksAfter.parsePollOption(nil))
        }

        func testEveryPollOptionByteRoundTrips() {
            for length in 1 ... 6 {
                for byte in 0 ... 255 {
                    let data = Data((0 ..< length).map { UInt8((byte + $0 * 67) % 256) })
                    let standard = data.base64EncodedString()
                    let url = standard.replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
                    XCTAssertEqual(LinksAfter.parsePollOption(url), data)
                    XCTAssertEqual(LinksAfter.parsePollOption(standard), data)
                }
            }
        }
    }
    '''))
(out / "Package.swift").write_text(textwrap.dedent('''\
    // swift-tools-version:5.9
    import PackageDescription

    let package = Package(name: "ForkChecks", targets: [
        .target(name: "LinksBefore"),
        .target(name: "LinksAfter"),
        .target(name: "SwiftSignalKit"),
        .target(name: "WebAppUI", dependencies: ["SwiftSignalKit"]),
        .testTarget(name: "LinksTests", dependencies: ["LinksBefore", "LinksAfter"]),
        .testTarget(name: "WebAppUITests", dependencies: ["WebAppUI", "SwiftSignalKit"]),
    ])
    '''))
