public import Amazon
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
        if start > 0 {
            held.removeFirst(start)
            start = 0
        }
        held += bytes
    }

    public mutating func next() throws(Amazon.EventStream.Error) -> Amazon.EventStream.Message? {
        typealias Prelude = Amazon.EventStream.Prelude
        let rest = held[start...]
        guard rest.count >= Prelude.size else { return nil }
        let prelude = if let held = self.prelude { held } else { try Prelude(rest) }
        self.prelude = prelude
        guard rest.count >= prelude.total else { return nil }
        let message = rest.prefix(prelude.total)
        let body = message.dropLast(Prelude.checksum)
        let stated = Prelude.unsigned(message.suffix(Prelude.checksum))
        let computed = CRC<UInt32>.checksum(body, .v42)
        guard stated == computed else { throw .messageChecksum(stated: stated, computed: computed) }
        var written = body.dropFirst(Prelude.size).prefix(prelude.headers)
        var headers: [Amazon.EventStream.Header] = []
        var names: Set<String> = []
        while !written.isEmpty {
            let header = try Amazon.EventStream.Header(from: &written)
            guard names.insert(header.name).inserted else { throw .duplicate(header.name) }
            headers.append(header)
        }
        start += prelude.total
        self.prelude = nil
        return .init(headers: headers, payload: Array(body.dropFirst(Prelude.size + prelude.headers)))
    }

    public func finish() throws(Amazon.EventStream.Error) {
        guard start == held.count else { throw .cut }
    }
}
