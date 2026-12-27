public import Amazon
import Binary
public import Byte
import CRC

extension Amazon.EventStream {

    public struct Message: Sendable, Hashable {

        public var headers: [Header]

        public var payload: [Byte]

        public init(headers: [Header] = [], payload: [Byte] = []) {
            self.headers = headers
            self.payload = payload
        }
    }
}

extension Amazon.EventStream.Message {

    static var payloadLimit: Int { 25_165_824 }

    static var headersLimit: Int { 131_072 }

    public subscript(_ name: String) -> Amazon.EventStream.Header.Value? {
        headers.first { $0.name == name }?.value
    }

    public func bytes() throws(Amazon.EventStream.Error) -> [Byte] {
        var written: [Byte] = []
        var names: Set<String> = []
        for header in headers {
            guard names.insert(header.name).inserted else { throw .duplicate(header.name) }
            try header.write(into: &written)
        }
        guard written.count <= Self.headersLimit, payload.count <= Self.payloadLimit else { throw .tooLong }
        var bytes: [Byte] = []
        let total = Amazon.EventStream.Prelude.size + written.count + payload.count + Amazon.EventStream.Prelude.checksum
        bytes.reserveCapacity(total)
        UInt32(total).bytes(into: &bytes, endianness: .big)
        UInt32(written.count).bytes(into: &bytes, endianness: .big)
        CRC<UInt32>.checksum(bytes, .v42).bytes(into: &bytes, endianness: .big)
        bytes += written
        bytes += payload
        CRC<UInt32>.checksum(bytes, .v42).bytes(into: &bytes, endianness: .big)
        return bytes
    }
}
