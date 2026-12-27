public import Amazon
import Binary
public import Byte
import CRC

extension Amazon.EventStream {

    public struct Parser {

        private var held: [Byte] = []

        private var start = 0

        private var prelude: Prelude?

        public init() {}
    }
}

extension Amazon.EventStream.Parser {

    public mutating func append(_ bytes: [Byte]) {
        held.removeSubrange(held.prefix(start).indices)
        start = 0
        held += bytes
    }

    public mutating func next() throws(Amazon.EventStream.Error) -> Amazon.EventStream.Message? {
        typealias Prelude = Amazon.EventStream.Prelude
        let rest = held.dropFirst(start)
        if self.prelude == nil { self.prelude = try Prelude(rest) }
        guard let prelude else { return nil }
        guard rest.count >= Int(prelude.total),
            let stated = UInt32(bytes: rest.prefix(Int(prelude.total)).suffix(Prelude.checksum), endianness: .big)
        else { return nil }
        let body = rest.prefix(Int(prelude.total)).dropLast(Prelude.checksum)
        let computed = CRC<UInt32>.checksum(body, .v42)
        guard stated == computed else { throw .messageChecksum(stated: stated, computed: computed) }
        var written = body.dropFirst(Prelude.size).prefix(Int(prelude.headers))
        var headers: [Amazon.EventStream.Header] = []
        var names: Set<String> = []
        while !written.isEmpty {
            let header = try Amazon.EventStream.Header(from: &written)
            guard names.insert(header.name).inserted else { throw .duplicate(header.name) }
            headers.append(header)
        }
        start = rest.dropFirst(Int(prelude.total)).startIndex
        self.prelude = nil
        return .init(headers: headers, payload: Array(body.dropFirst(Prelude.size + Int(prelude.headers))))
    }

    public func finish() throws(Amazon.EventStream.Error) {
        guard start == held.count else { throw .cut }
    }
}

extension Amazon.EventStream.Parser: Swift.Sendable {}
