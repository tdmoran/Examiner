import Foundation

enum Base64Audio {
    /// Encode raw audio data to base64 string.
    static func encode(_ data: Data) -> String {
        data.base64EncodedString()
    }

    /// Decode base64 string to raw audio data.
    static func decode(_ string: String) -> Data? {
        Data(base64Encoded: string)
    }

    /// Encode Float32 sample array to base64 (server expects float32 PCM).
    static func encodeFloat32Samples(_ samples: [Float]) -> String {
        let data = samples.withUnsafeBufferPointer { buffer in
            Data(buffer: buffer)
        }
        return data.base64EncodedString()
    }

    /// Decode base64 to Float32 samples.
    static func decodeToFloat32Samples(_ base64String: String) -> [Float]? {
        guard let data = Data(base64Encoded: base64String) else { return nil }
        let count = data.count / MemoryLayout<Float>.size
        guard count > 0 else { return nil }
        return data.withUnsafeBytes { raw in
            let buffer = raw.bindMemory(to: Float.self)
            return Array(buffer.prefix(count))
        }
    }
}
