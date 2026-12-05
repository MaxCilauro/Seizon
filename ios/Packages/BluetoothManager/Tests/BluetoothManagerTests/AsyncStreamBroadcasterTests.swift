//
//  AsyncStreamBroadcasterTests.swift
//  BluetoothManager
//

import Testing

@testable import BluetoothManager

struct AsyncStreamBroadcasterTests {

    @Test func newStreamStartsWithCurrentValue() async {
        let broadcaster = AsyncStreamBroadcaster(initialValue: "first")

        broadcaster.broadcast("second")

        var iterator = broadcaster.makeStream().makeAsyncIterator()

        #expect(await iterator.next(isolation: #isolation) == "second")
    }

    @Test func broadcastReachesEveryStream() async {
        let broadcaster = AsyncStreamBroadcaster(initialValue: "first")
        var firstIterator = broadcaster.makeStream().makeAsyncIterator()
        var secondIterator = broadcaster.makeStream().makeAsyncIterator()

        #expect(await firstIterator.next(isolation: #isolation) == "first")
        #expect(await secondIterator.next(isolation: #isolation) == "first")

        broadcaster.broadcast("second")

        #expect(await firstIterator.next(isolation: #isolation) == "second")
        #expect(await secondIterator.next(isolation: #isolation) == "second")
    }

    @Test func currentValueFollowsBroadcast() {
        let broadcaster = AsyncStreamBroadcaster(initialValue: "first")

        broadcaster.broadcast("second")

        #expect(broadcaster.currentValue == "second")
    }

    @Test func slowStreamKeepsOnlyNewestValue() async {
        let broadcaster = AsyncStreamBroadcaster(initialValue: "first")
        var iterator = broadcaster.makeStream().makeAsyncIterator()

        #expect(await iterator.next(isolation: #isolation) == "first")

        broadcaster.broadcast("second")
        broadcaster.broadcast("third")

        #expect(await iterator.next(isolation: #isolation) == "third")
    }

    @Test func releasedStreamIsRemoved() {
        let broadcaster = AsyncStreamBroadcaster(initialValue: "first")

        _ = broadcaster.makeStream()

        #expect(broadcaster.openStreamCount == 0)
    }

    @Test func streamEndsWhenBroadcasterIsReleased() async {
        var iterator = makeStreamOfReleasedBroadcaster().makeAsyncIterator()

        #expect(await iterator.next(isolation: #isolation) == "first")
        #expect(await iterator.next(isolation: #isolation) == nil)
    }

    private func makeStreamOfReleasedBroadcaster() -> AsyncStream<String> {
        AsyncStreamBroadcaster(initialValue: "first").makeStream()
    }
}
