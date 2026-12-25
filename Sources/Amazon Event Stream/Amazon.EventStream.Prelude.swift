import Amazon
import Binary
import Byte
import CRC

extension Amazon.EventStream {

    struct Prelude {

        let total: Int

        let headers: Int
    }
}

extension Amazon.EventStream.Prelude {

    static let checksum = 4

    static let size = 12

    init(_ bytes: ArraySlice<Byte>) throws(Amazon.EventStream.Error) {
        let words = bytes.prefix(Self.size)
        let stated = Self.unsigned(words.dropFirst(8))
        let computed = CRC<UInt32>.checksum(words.prefix(8), .v42)
        guard stated == computed else { throw .preludeChecksum(stated: stated, computed: computed) }
        let (total, headers) = (Self.unsigned(words.prefix(4)), Self.unsigned(words.dropFirst(4).prefix(4)))
        guard let whole = Int(exactly: total), let part = Int(exactly: headers), whole >= Self.size + Self.checksum,
            part <= whole - Self.size - Self.checksum
        else { throw .length(total: total, headers: headers) }
        self.total = whole
        self.headers = part
    }

    static func unsigned(_ bytes: ArraySlice<Byte>) -> UInt32 {
        UInt32(bytes: bytes, endianness: .big) ?? 0
    }
}
