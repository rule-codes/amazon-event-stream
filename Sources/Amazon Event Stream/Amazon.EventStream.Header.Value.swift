public import Amazon
public import Byte
public import IETF_RFC_9562

extension Amazon.EventStream.Header {

    // UNFROZEN: the wire format numbers its types, and a later edition may number more
    public enum Value: Sendable, Hashable {

        case flag(Bool)

        case byte(Int8)

        case short(Int16)

        case integer(Int32)

        case long(Int64)

        case bytes([Byte])

        case text(String)

        case timestamp(milliseconds: Int64)

        case uuid(IETF.RFC.`9562`.UUID)
    }
}

extension Amazon.EventStream.Header.Value {

    public var text: String? {
        guard case .text(let text) = self else { return nil }
        return text
    }
}
