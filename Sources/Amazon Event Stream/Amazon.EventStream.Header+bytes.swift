import Amazon
import Binary
import Byte
import IETF_RFC_9562

extension Amazon.EventStream.Header {

    func write(into bytes: inout [Byte]) throws(Amazon.EventStream.Error) {
        let key = name.utf8
        guard !key.isEmpty, let length = UInt8(exactly: key.count) else { throw .header }
        bytes.append(Byte(bitPattern: length))
        bytes += key.map(Byte.init(bitPattern:))
        switch value {
        case .flag(let flag): bytes.append(Byte(bitPattern: flag ? 0 : 1))
        case .byte(let value): Self.write(value, as: 2, into: &bytes)
        case .short(let value): Self.write(value, as: 3, into: &bytes)
        case .integer(let value): Self.write(value, as: 4, into: &bytes)
        case .long(let value): Self.write(value, as: 5, into: &bytes)
        case .bytes(let value): try Self.write(value, as: 6, into: &bytes)
        case .text(let value): try Self.write(value.utf8.map(Byte.init(bitPattern:)), as: 7, into: &bytes)
        case .timestamp(let milliseconds): Self.write(milliseconds, as: 8, into: &bytes)

        case .uuid(let value):
            bytes.append(Byte(bitPattern: 9))
            bytes += value.byteArray.map(Byte.init(bitPattern:))
        }
    }

    private static func write(_ value: some FixedWidthInteger, as type: UInt8, into bytes: inout [Byte]) {
        bytes.append(Byte(bitPattern: type))
        value.bytes(into: &bytes, endianness: .big)
    }

    private static func write(_ value: [Byte], as type: UInt8, into bytes: inout [Byte]) throws(Amazon.EventStream.Error) {
        guard let length = Int16(exactly: value.count) else { throw .tooLong }
        write(length, as: type, into: &bytes)
        bytes += value
    }
}

extension Amazon.EventStream.Header {

    init(from bytes: inout ArraySlice<Byte>) throws(Amazon.EventStream.Error) {
        name = try Self.text(try Self.take(Int(try Self.integer(UInt8.self, from: &bytes)), from: &bytes))
        guard !name.isEmpty else { throw .header }
        let type = try Self.integer(UInt8.self, from: &bytes)
        switch type {
        case 0: value = .flag(true)
        case 1: value = .flag(false)
        case 2: value = .byte(try Self.integer(from: &bytes))
        case 3: value = .short(try Self.integer(from: &bytes))
        case 4: value = .integer(try Self.integer(from: &bytes))
        case 5: value = .long(try Self.integer(from: &bytes))
        case 6: value = .bytes(Array(try Self.counted(from: &bytes)))
        case 7: value = .text(try Self.text(try Self.counted(from: &bytes)))
        case 8: value = .timestamp(milliseconds: try Self.integer(from: &bytes))

        case 9:
            do throws(IETF.RFC.`9562`.UUID.Error) {
                value = .uuid(try IETF.RFC.`9562`.UUID(bytes.prefix(16).map({ $0.bitPattern })))
            } catch {
                throw .header
            }
            bytes = bytes.dropFirst(16)

        default: throw .headerType(type)
        }
    }

    private static func take(_ count: Int, from bytes: inout ArraySlice<Byte>) throws(Amazon.EventStream.Error) -> ArraySlice<Byte> {
        guard bytes.count >= count else { throw .header }
        defer { bytes = bytes.dropFirst(count) }
        return bytes.prefix(count)
    }

    private static func integer<Value: FixedWidthInteger>(
        _: Value.Type = Value.self,
        from bytes: inout ArraySlice<Byte>
    ) throws(Amazon.EventStream.Error) -> Value {
        let size = MemoryLayout<Value>.size
        guard let value = Value(bytes: bytes.prefix(size), endianness: .big) else { throw .header }
        bytes = bytes.dropFirst(size)
        return value
    }

    private static func counted(from bytes: inout ArraySlice<Byte>) throws(Amazon.EventStream.Error) -> ArraySlice<Byte> {
        try take(Int(try integer(UInt16.self, from: &bytes)), from: &bytes)
    }

    private static func text(_ bytes: ArraySlice<Byte>) throws(Amazon.EventStream.Error) -> String {
        guard let text = String(validating: bytes.lazy.map({ $0.bitPattern }), as: UTF8.self) else { throw .header }
        return text
    }
}
