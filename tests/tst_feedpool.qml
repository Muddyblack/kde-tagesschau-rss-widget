import QtQuick
import QtTest
import "../package/contents/ui/FeedPool.js" as FeedPool

TestCase {
    id: suite
    name: "FeedPool"

    Component {
        id: panel
        QtObject {
            property string subscription: ""
            property var feedOwner: null
            property bool isLoading: false
            property int revision: 0

            function cancelRequests() {
                isLoading = false;
            }
            function copyFeed(owner) {
                isLoading = owner.isLoading;
                revision = owner.revision;
            }
            Component.onDestruction: FeedPool.unsubscribe(this)
        }
    }

    function test_switchWhileLoading() {
        const peers = [];
        for (let i = 0; i < 4; ++i) {
            const item = createTemporaryObject(panel, suite);
            FeedPool.subscribe(item, "news");
            peers.push(item);
        }
        const first = peers[0];
        first.revision = 1;
        first.isLoading = true;
        FeedPool.publish(first);
        for (const peer of peers) {
            compare(peer.feedOwner, first);
            compare(peer.revision, 1);
            verify(peer.isLoading);
        }
        FeedPool.subscribe(first, "finance");
        compare(peers[1].feedOwner, peers[1]);
        verify(!peers[1].isLoading);
        peers[1].revision = 2;
        FeedPool.publish(peers[1]);
        compare(peers[3].revision, 2);
        compare(first.revision, 1);
        peers[1].destroy();
        tryVerify(() => peers[3].feedOwner === peers[2]);
    }
}
