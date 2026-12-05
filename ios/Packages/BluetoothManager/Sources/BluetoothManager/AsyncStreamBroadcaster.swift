//
//  AsyncStreamBroadcaster.swift
//  BluetoothManager
//

import Synchronization

final class AsyncStreamBroadcaster<Element: Sendable>: Sendable {

    private struct State {

        var currentValue: Element
        var continuations: [Int: AsyncStream<Element>.Continuation] = [:]
        var nextStreamIdentifier = 0
    }

    private let state: Mutex<State>

    var currentValue: Element {
        state.withLock { lockedState in
            lockedState.currentValue
        }
    }

    var openStreamCount: Int {
        state.withLock { lockedState in
            lockedState.continuations.count
        }
    }

    init(initialValue: Element) {
        state = Mutex(State(currentValue: initialValue))
    }

    deinit {
        state.withLock { lockedState in
            for continuation in lockedState.continuations.values {
                continuation.finish()
            }
        }
    }

    func makeStream() -> AsyncStream<Element> {
        let (stream, continuation) = AsyncStream.makeStream(
            of: Element.self,
            bufferingPolicy: .bufferingNewest(1)
        )

        let streamIdentifier = state.withLock { lockedState in
            let streamIdentifier = lockedState.nextStreamIdentifier

            lockedState.nextStreamIdentifier += 1
            lockedState.continuations[streamIdentifier] = continuation
            continuation.yield(lockedState.currentValue)

            return streamIdentifier
        }

        continuation.onTermination = { [weak self] _ in
            self?.removeStream(streamIdentifier)
        }

        return stream
    }

    func broadcast(_ value: Element) {
        state.withLock { lockedState in
            lockedState.currentValue = value

            for continuation in lockedState.continuations.values {
                continuation.yield(value)
            }
        }
    }

    private func removeStream(_ streamIdentifier: Int) {
        state.withLock { lockedState in
            lockedState.continuations[streamIdentifier] = nil
        }
    }
}
