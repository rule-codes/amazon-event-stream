public import Amazon
public import Byte
public import IETF_RFC_6838

extension Amazon.EventStream {

    // UNFROZEN: a later edition of the specification may name another kind of message
    public enum Event: Sendable, Hashable {

        case event(String, Message)

        case exception(String, Message)

        case error(code: String, message: String)
    }
}

extension Amazon.EventStream.Event {

    private static let messageType = ":message-type"
    private static let eventType = ":event-type"
    private static let exceptionType = ":exception-type"
    private static let errorCode = ":error-code"
    private static let errorMessage = ":error-message"
    private static let contentType = ":content-type"

    public static let initialResponse = "initial-response"

    public init(_ message: Amazon.EventStream.Message) throws(Amazon.EventStream.Error) {
        switch message[Self.messageType]?.text {
        case "event":
            guard let type = message[Self.eventType]?.text else { throw .event }
            self = .event(type, message)

        case "exception":
            guard let type = message[Self.exceptionType]?.text else { throw .event }
            self = .exception(type, message)

        case "error":
            guard let code = message[Self.errorCode]?.text else { throw .event }
            self = .error(code: code, message: message[Self.errorMessage]?.text ?? "")

        default: throw .event
        }
    }

    public static func event(
        _ type: String,
        contentType: IETF.RFC.`6838`.MediaType? = nil,
        headers: [Amazon.EventStream.Header] = [],
        payload: [Byte] = []
    ) -> Self {
        .event(type, message("event", eventType, type, contentType, headers, payload))
    }

    public static func exception(_ type: String, contentType: IETF.RFC.`6838`.MediaType? = nil, payload: [Byte] = []) -> Self {
        .exception(type, message("exception", exceptionType, type, contentType, [], payload))
    }

    public var message: Amazon.EventStream.Message {
        switch self {
        case .event(_, let message), .exception(_, let message): message

        case .error(let code, let message):
            .init(headers: [
                .init(Self.messageType, .text("error")), .init(Self.errorCode, .text(code)), .init(Self.errorMessage, .text(message)),
            ])
        }
    }

    private static func message(
        _ kind: String,
        _ key: String,
        _ type: String,
        _ contentType: IETF.RFC.`6838`.MediaType?,
        _ headers: [Amazon.EventStream.Header],
        _ payload: [Byte]
    ) -> Amazon.EventStream.Message {
        var all: [Amazon.EventStream.Header] = [.init(messageType, .text(kind)), .init(key, .text(type))]
        if let contentType { all.append(.init(Self.contentType, .text("\(contentType)"))) }
        return .init(headers: all + headers, payload: payload)
    }
}
