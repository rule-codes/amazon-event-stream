import Amazon
import Binary
import Byte
import CRC

extension Amazon.EventStream {

    struct Prelude {

        let total: UInt32

        let headers: UInt32
    }
}

extension Amazon.EventStream.Prelude {

    static var checksum: Int { 4 }

    static var size: Int { 12 }

    init?(_ bytes: ArraySlice<Byte>) throws(Amazon.EventStream.Error) {
        guard let total = UInt32(bytes: bytes.prefix(4), endianness: .big),
            let headers = UInt32(bytes: bytes.dropFirst(4).prefix(4), endianness: .big),
            let stated = UInt32(bytes: bytes.dropFirst(8).prefix(4), endianness: .big)
        else { return nil }
        let computed = CRC<UInt32>.checksum(bytes.prefix(8), .v42)
        guard stated == computed else { throw .preludeChecksum(stated: stated, computed: computed) }
        guard let whole = Int(exactly: total), let part = Int(exactly: headers), whole >= Self.size + Self.checksum,
            part <= whole - Self.size - Self.checksum
        else { throw .length(total: total, headers: headers) }
        self.total = total
        self.headers = headers
    }
}
