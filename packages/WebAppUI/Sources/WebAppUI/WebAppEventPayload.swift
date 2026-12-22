import SwiftSignalKit
import TelegramCore

enum WebAppEventPayload {
    static func biometryInfo(available: Bool, type: String, accessRequested: Bool, accessGranted: Bool, tokenSaved: Bool, deviceId: String) -> JSON {
        ["available": available, "type": type, "access_requested": accessRequested, "access_granted": accessGranted, "token_saved": tokenSaved, "device_id": deviceId]
    }

    static let alreadyFullscreen: JSON = ["error": "ALREADY_FULLSCREEN"]
}

func webAppContactSent(_ share: Signal<Bool, NoError>) -> Signal<Bool, NoError> {
    Signal { subscriber in
        let sent = Atomic(value: false)
        return share.start(next: { value in
            if value, !sent.swap(true) { subscriber.putNext(true) }
        }, completed: {
            if !sent.with({ $0 }) { subscriber.putNext(false) }
            subscriber.putCompletion()
        })
    }
}
