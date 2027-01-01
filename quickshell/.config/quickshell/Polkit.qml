pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Polkit

// polkit agent: one request at a time, queued by quickshell
Singleton {
  id: root

  readonly property var flow: agent.flow
  // asked as someone else: their name, for the prompt
  readonly property var who: flow?.selectedIdentity ?? null
  readonly property string other: who && who.string !== Quickshell.env("USER") ? (who.displayName || who.string) : ""
  // locked or locking: waits for the unlock
  readonly property bool wanted: !!flow && !Lock.locked && !Lock.curtain
  // never logged, never passed to a command
  property string buffer: ""
  property bool checking: false
  // sent dots, shown while checking
  property int held: 0
  property bool wrong: false
  // accepted: shows accent a moment, then goes
  property bool ok: false
  signal failed()
  // typing again hides the error
  onBufferChanged: if (buffer)
    wrong = false

  onWantedChanged: {
    if (wanted) {
      away.stop();
      Shell.interrupt("auth");
      return;
    }
    buffer = "";
    away.interval = ok ? Theme.morph + 150 : 0;
    away.restart();
  }
  // the next queued one may follow at once
  Timer {
    id: away
    onTriggered: if (!root.wanted) Shell.resume("auth")
  }
  // a new one starts clean; the old state stays while it closes
  onFlowChanged: {
    if (!flow)
      return;
    buffer = "";
    checking = false;
    held = 0;
    wrong = false;
    ok = false;
    // quickshell asks the first identity: you, if you're one of them, once per prompt
    const ids = flow.identities;
    for (let i = 0; i < ids.length; i++) {
      if (!ids[i].isGroup && ids[i].string === Quickshell.env("USER")) {
        if (ids[i] !== flow.selectedIdentity)
          flow.selectedIdentity = ids[i];
        break;
      }
    }
  }

  function submit() {
    if (!flow || checking || !flow.isResponseRequired || !buffer)
      return;
    held = buffer.length;
    checking = true;
    wrong = false;
    flow.submit(buffer);
    buffer = "";
  }
  function cancel() {
    if (flow && !flow.isCompleted)
      flow.cancelAuthenticationRequest();
  }

  Connections {
    target: root.flow
    function onAuthenticationFailed() {
      root.failed();
      root.checking = false;
      root.wrong = true;
      root.held = 0;
    }
    function onAuthenticationSucceeded() {
      root.ok = true;
      root.checking = false;
    }
    function onIsCompletedChanged() {
      if (root.flow?.isCompleted)
        root.checking = false;
    }
  }

  PolkitAgent {
    id: agent
  }
  // another agent holds the session
  Timer {
    running: true
    interval: 3000
    onTriggered: {
      if (!agent.isRegistered) {
        console.warn("polkit: agent not registered");
        Osd.notify("", "Polkit agent not registered", "", true, 4000);
      }
    }
  }
}
