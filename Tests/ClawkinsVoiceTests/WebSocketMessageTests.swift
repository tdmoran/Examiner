#if canImport(XCTest)
import XCTest
@testable import ClawkinsVoice

final class WebSocketMessageTests: XCTestCase {
    func testStartListeningJSON() {
        XCTAssertEqual(ClientMessage.startListening.toJSON(), #"{"type":"start_listening"}"#)
    }

    func testStopListeningJSON() {
        XCTAssertEqual(ClientMessage.stopListening.toJSON(), #"{"type":"stop_listening"}"#)
    }

    func testPingJSON() {
        XCTAssertEqual(ClientMessage.ping.toJSON(), #"{"type":"ping"}"#)
    }

    func testAudioJSON() {
        let json = ClientMessage.audio(base64: "AAAA").toJSON()
        XCTAssertTrue(json.contains(#""type":"audio""#))
        XCTAssertTrue(json.contains(#""data":"AAAA""#))
    }
}
#endif
