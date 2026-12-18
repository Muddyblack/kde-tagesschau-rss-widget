.pragma library

// Keep only live subscriptions. Each feed has one timer and one parser.
const feeds = new Map();

function subscribe(panel, key) {
    unsubscribe(panel);
    if (!key)
        return;
    const members = feeds.get(key) || [];
    members.push(panel);
    feeds.set(key, members);
    panel.subscription = key;
    panel.feedOwner = members[0];
    if (members.length > 1)
        panel.copyFeed(members[0]);
}

function unsubscribe(panel) {
    const key = panel.subscription;
    const members = feeds.get(key);
    if (!members)
        return;
    const first = members[0] === panel;
    members.splice(members.indexOf(panel), 1);
    panel.subscription = "";
    panel.feedOwner = null;
    panel.cancelRequests();
    if (!members.length)
        feeds.delete(key);
    else if (first) {
        members[0].isLoading = false;
        for (const peer of members)
            peer.feedOwner = members[0];
    }
}

function publish(panel) {
    const members = feeds.get(panel.subscription);
    if (members && members[0] === panel)
        for (const peer of members.slice(1))
            peer.copyFeed(panel);
}

// A promoted panel has its own persistent notification list.
const recent = new Set();

function claimed(key) {
    if (recent.has(key))
        return true;
    recent.add(key);
    if (recent.size > 300)
        recent.delete(recent.values().next().value);
    return false;
}
