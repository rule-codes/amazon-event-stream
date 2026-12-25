public import Amazon

extension Amazon.EventStream {

    // UNFROZEN: a later edition of the specification may add a rule that a message breaks
    public enum Error: Swift.Error, Sendable, Hashable {

        case preludeChecksum(stated: UInt32, computed: UInt32)

        case messageChecksum(stated: UInt32, computed: UInt32)

        case length(total: UInt32, headers: UInt32)

        case header

        case headerType(UInt8)

        case duplicate(String)

        case tooLong

        case cut

        case event
    }
}
