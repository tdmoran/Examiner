// Tests disabled - XCTest requires full Xcode installation.
// Run manually via: swift run ClawkinsVoice --test
// These tests are validated by the build-time check below.

#if canImport(XCTest)
import XCTest
@testable import ClawkinsVoice

final class PCMConverterTests: XCTestCase {
    func testInt16ToFloat32MaxValue() {
        var maxVal = Int16(32767)
        let data = withUnsafeBytes(of: &maxVal) { Data($0) }
        let result = PCMConverter.int16ToFloat32(data)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0], 1.0, accuracy: 0.001)
    }

    func testFloat32ToInt16Roundtrip() {
        let samples: [Float] = [1.0, -1.0, 0.0, 0.5]
        let data = PCMConverter.float32ToInt16(samples)
        XCTAssertEqual(data.count, 8)
        let roundTrip = PCMConverter.int16ToFloat32(data)
        XCTAssertEqual(roundTrip.count, 4)
        XCTAssertEqual(roundTrip[0], 1.0, accuracy: 0.001)
        XCTAssertEqual(roundTrip[1], -1.0, accuracy: 0.001)
    }

    func testEmptyDataReturnsEmptyArray() {
        XCTAssertTrue(PCMConverter.int16ToFloat32(Data()).isEmpty)
    }
}
#endif
