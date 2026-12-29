import QtQuick

// the keys on screen: one that left the list stays in its place, leaving, until done()
QtObject {
  id: k
  property var source: []
  property string key: "name"
  // left: { k, i }, i its place when it left
  property var gone: []
  readonly property var rows: {
    const out = source.map(o => o[key]);
    for (const g of gone)
      out.splice(Math.min(g.i, out.length), 0, g.k);
    return out;
  }
  function get(id) { return source.find(o => o && o[key] === id) ?? null; }
  function leaving(id) { return gone.some(g => g.k === id); }
  function done(id) { gone = gone.filter(g => g.k !== id); }
  property var seen: []
  onSourceChanged: {
    const cur = source.map(o => o[key]);
    // a key back in the list stops leaving
    const still = gone.filter(g => !cur.includes(g.k));
    seen.forEach((s, i) => {
      if (!cur.includes(s) && !still.some(g => g.k === s))
        still.push({ k: s, i: i });
    });
    gone = still;
    seen = cur;
  }
  Component.onCompleted: seen = source.map(o => o[key])
}
