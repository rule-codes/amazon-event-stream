import Amazon_Event_Stream
import Byte
import IETF_RFC_6838
import IETF_RFC_9562
import Testing

@Suite
struct `Amazon.EventStream Tests` {
    typealias EventStream = Amazon.EventStream

    static func bytes(_ hex: String) -> [Byte] {
        let digits = hex.compactMap(\.hexDigitValue)
        return stride(from: 0, to: digits.count, by: 2).map { Byte(bitPattern: UInt8(digits[$0] << 4 | digits[$0 + 1])) }
    }

    static func bytes(text: String) -> [Byte] { text.utf8.map(Byte.init(bitPattern:)) }

    static func messages(_ bytes: [Byte], by size: Int) throws -> [EventStream.Message] {
        var parser = EventStream.Parser()
        var messages: [EventStream.Message] = []
        for start in stride(from: 0, to: bytes.count, by: size) {
            parser.append(Array(bytes[start...].prefix(size)))
            while let message = try parser.next() { messages.append(message) }
        }
        try parser.finish()
        return messages
    }

    static let payload = bytes(text: "{'foo':'bar'}")

    static let right: [(hex: String, message: EventStream.Message)] = [
        (
            "000000cc000000af0fae64ca0a6576656e742d74797065040000a00c0c636f6e74656e742d747970650700106170706c69636174696f6e2f6a736f6e0a626f6f6c2066616c73650109626f6f6c207472756500046279746502cf08627974652062756606001449276d2061206c6974746c6520746561706f74210974696d657374616d70080000000000845fed05696e74313603002a05696e7436340500000000028757b20475756964090102030405060708090a0b0c0d0e0f107b27666f6f273a27626172277daba5f10c",
            .init(
                headers: [
                    .init("event-type", .integer(40972)), .init("content-type", .text("application/json")), .init("bool false", .flag(false)),
                    .init("bool true", .flag(true)), .init("byte", .byte(-49)), .init("byte buf", .bytes(bytes(text: "I'm a little teapot!"))),
                    .init("timestamp", .timestamp(milliseconds: 8_675_309)), .init("int16", .short(42)), .init("int64", .long(42_424_242)),
                    .init("uuid", .uuid(.init(bytes: (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16)))),
                ],
                payload: payload
            )
        ),
        ("000000100000000005c248eb7d98c8ff", .init()),
        ("0000002d0000001041c424b80a6576656e742d74797065040000a00c7b27666f6f273a27626172277d36f480a0", .init(headers: [.init("event-type", .integer(40972))], payload: payload)),
        ("0000001d00000000fd528c5a7b27666f6f273a27626172277dc3653936", .init(payload: payload)),
        (
            "0000003d0000002007fd83960c636f6e74656e742d747970650700106170706c69636174696f6e2f6a736f6e7b27666f6f273a27626172277d8d9c08b1",
            .init(headers: [.init("content-type", .text("application/json"))], payload: payload)
        ),
    ]

    @Test(arguments: 0..<5)
    func `each right message of Amazon's test vectors is read and written, however its bytes arrive`(index: Int) throws {
        let (hex, message) = Self.right[index]
        let bytes = Self.bytes(hex)
        for size in [1, 7, bytes.count] { #expect(try Self.messages(bytes, by: size) == [message]) }
        #expect(try message.bytes() == bytes)
    }

    static let wrong = "0000001d00000000fd528c5a5b27666f6f273a27626172277dc3653936"

    @Test(arguments: [
        ("0000003d0000002107fd83960c636f6e74656e742d747970650700106170706c69636174696f6e2f6a736f6e7b27666f6f273a27626172277d8d9c08b1", true),
        ("0000003e0000002007fd83960c636f6e74656e742d747970650700106170706c69636174696f6e2f6a736f6e7b27666f6f273a27626172277d8d9c08b1", true),
        ("0000003d0000002007fd83960c636f6e74656e742d747970650700106170706c69636174696f6e2f6a736f6e7b61666f6f273a27626172277d8d9c08b1", false), (wrong, false),
    ])
    func `each wrong message of Amazon's test vectors throws for its checksum`(hex: String, isPrelude: Bool) {
        let error = #expect(throws: EventStream.Error.self) { try Self.messages(Self.bytes(hex), by: 1) }
        switch error {
        case .preludeChecksum: #expect(isPrelude)
        case .messageChecksum: #expect(!isPrelude)
        default: Issue.record("\(String(describing: error))")
        }
    }

    @Test
    func `messages follow one another, and one that is cut throws at the end`() throws {
        let bytes = try Self.right.flatMap { try $0.message.bytes() }
        #expect(try Self.messages(bytes, by: 11) == Self.right.map(\.message))
        #expect(throws: EventStream.Error.cut) { try Self.messages(bytes.dropLast(), by: 11) }
        #expect(throws: EventStream.Error.cut) { try Self.messages(Self.bytes("0000"), by: 1) }
    }

    @Test
    func `a parser that threw throws again and gives nothing after the fault`() throws {
        var parser = EventStream.Parser()
        parser.append(Self.bytes(Self.wrong) + (try EventStream.Message().bytes()))
        #expect(throws: EventStream.Error.self) { try parser.next() }
        #expect(throws: EventStream.Error.self) { try parser.next() }
    }

    @Test
    func `a header without a name, one given twice and one too long are not written`() {
        let twice = EventStream.Header("a", .flag(true))
        #expect(throws: EventStream.Error.header) { try EventStream.Message(headers: [.init("", .flag(true))]).bytes() }
        #expect(throws: EventStream.Error.duplicate("a")) { try EventStream.Message(headers: [twice, twice]).bytes() }
        let long = EventStream.Header("a", .text(String(repeating: "x", count: 32_768)))
        #expect(throws: EventStream.Error.tooLong) { try EventStream.Message(headers: [long]).bytes() }
    }

    @Test
    func `a message is an event, an exception or an error by its headers`() throws {
        let type = try IETF.RFC.`6838`.MediaType("application/json")
        let event = EventStream.Event.event("chunk", contentType: type, payload: Self.payload)
        #expect(event.message[":event-type"] == .text("chunk") && event.message[":content-type"] == .text("application/json"))
        let all = [event, .exception("throttlingException"), .error(code: "InternalError", message: "It broke.")]
        for one in all { #expect(try EventStream.Event(one.message) == one) }
        #expect(throws: EventStream.Error.event) { try EventStream.Event(.init()) }
        #expect(throws: EventStream.Error.event) { try EventStream.Event(.init(headers: [.init(":message-type", .text("event"))])) }
    }
}
