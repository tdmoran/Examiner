#if canImport(XCTest)
import XCTest
@testable import ClawkinsVoice

final class TextCleanerTests: XCTestCase {
    func testRemovesBold() {
        XCTAssertEqual(TextCleaner.cleanForSpeech("This is **bold** text"), "This is bold text")
    }

    func testRemovesHeaders() {
        XCTAssertEqual(TextCleaner.cleanForSpeech("## Hello World"), "Hello World")
    }

    func testRemovesInlineCode() {
        XCTAssertEqual(TextCleaner.cleanForSpeech("Use `print()` to debug"), "Use print() to debug")
    }

    func testRemovesURLs() {
        XCTAssertEqual(TextCleaner.cleanForSpeech("Visit https://example.com for details"), "Visit for details")
    }

    func testHandlesEmpty() {
        XCTAssertEqual(TextCleaner.cleanForSpeech(""), "")
    }

    func testRemovesLinks() {
        XCTAssertEqual(TextCleaner.cleanForSpeech("Click [here](https://example.com) now"), "Click here now")
    }
}
#endif
