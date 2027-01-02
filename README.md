# amazon-event-stream

Not affiliated with or endorsed by Amazon.

The Amazon Event Stream Specification for Swift: the binary messages of application/vnd.amazon.eventstream, read and written.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/amazon-event-stream", branch: "main")`
- `.product(name: "Amazon Event Stream", package: "amazon-event-stream")`

## Products

- `Amazon Event Stream` (library)

```swift
var parser = Amazon.EventStream.Parser()
parser.append(bytes)
while let message = try parser.next() {
    switch try Amazon.EventStream.Event(message) {
    case .event(let name, let message): print(name, message.payload.count)
    case .exception(let name, _): print("refused:", name)
    case .error(let code, let text): print("failed:", code, text)
    }
}
try parser.finish()
```

The bytes may arrive in pieces of any size. Both checksums of a message are checked; after a fault the parser throws at each call, because the specification ends the stream there. `finish` throws when the bytes stop within a message. The limits of a message's size (24 MB of payload, 128 kB of headers) hold for what is written: the specification forbids a client to check them.

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Editions

Implements the [Amazon Event Stream Specification](https://smithy.io/2.0/aws/amazon-eventstream.html) of Smithy 2.0. The signature of each message, which a stream of requests needs, is not in it.

## Interface

### Amazon_Event_Stream

- `Amazon.EventStream` (enum)
- `Amazon.EventStream.Error` (enum)
- `Amazon.EventStream.Event` (enum)
- `Amazon.EventStream.Header` (struct)
- `Amazon.EventStream.Header.Value` (enum)
- `Amazon.EventStream.Message` (struct)
- `Amazon.EventStream.Parser` (struct)
