import Foundation
import TelegramCore
import SwiftSignalKit
import TelegramContext
import LoomCore

func popularPeerMenu(for peer: EnginePeer, saved: Bool, context: any AccountContextProtocol) -> Signal<ChatListRowMenu?, NoError> {
    guard saved else {
        let remove = SearchPeerMenuRemoval(kind: "popular", perform: {
            _ = context.engine.peers.removeRecentPeer(peerId: peer.id).start()
        })
        return searchPeerMenu(peer: peer, context: context, remove: remove)
    }
    return searchPeerReadFacts(context: context, peerId: peer.id) |> map { facts -> ChatListRowMenu? in
        var record = facts
        record["kind"] = .string("read")
        return ChatListRowMenu(record: .record(LoomRecord(record)), perform: { id in
            ChatListRowItem.setUnread(ChatListRowMenu.action(id) == "unread", context: context, peerIds: [peer.id])
        })
    }
}
