import SwiftSignalKit

func webAppContactResult(_ share: Signal<Bool, NoError>) -> Signal<Bool, NoError> {
    return Signal { subscriber in
        let sent = Atomic<Bool>(value: false)
        return share.start(next: { value in
            if value, !sent.swap(true) { subscriber.putNext(true) }
        }, completed: {
            if !sent.with({ $0 }) { subscriber.putNext(false) }
            subscriber.putCompletion()
        })
    }
}
