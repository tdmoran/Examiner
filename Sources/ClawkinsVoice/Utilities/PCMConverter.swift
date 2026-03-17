import Foundation

enum PCMConverter {
    /// Convert Int16 PCM bytes to Float32 samples normalized to [-1, 1].
    static func int16ToFloat32(_ data: Data) -> [Float] {
        let sampleCount = data.count / 2
        guard sampleCount > 0 else { return [] }

        return data.withUnsafeBytes { raw in
            let buffer = raw.bindMemory(to: Int16.self)
            return (0..<sampleCount).map { i in
                Float(buffer[i]) / 32768.0
            }
        }
    }

    /// Convert Float32 samples to Int16 PCM bytes.
    static func float32ToInt16(_ samples: [Float]) -> Data {
        var data = Data(capacity: samples.count * 2)
        for sample in samples {
            let clamped = max(-1.0, min(1.0, sample))
            var int16Value = Int16(clamped * 32767.0)
            withUnsafeBytes(of: &int16Value) { data.append(contentsOf: $0) }
        }
        return data
    }
}
