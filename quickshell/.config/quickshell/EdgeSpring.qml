import QtQuick

// one spring per edge, damped against the goal's speed
QtObject {
  id: root
  property var goal: []
  // jump instead of springing
  property bool snap: false
  // an edge that follows its goal directly
  property int follow: -1
  // never ahead of a moving goal
  property bool settle: false
  property real damping: Theme.damping
  property real stiffness: Theme.stiffness
  property var edge: goal
  property var vel: goal.map(() => 0)
  property var was: goal
  property real wasAt: 0
  readonly property bool running: springs.running

  Component.onCompleted: {
    edge = goal.slice();
    was = goal.slice();
    vel = goal.map(() => 0);
  }
  onGoalChanged: {
    if ((snap || edge.length !== goal.length) && !springs.running) {
      edge = goal;
      was = goal;
      vel = goal.map(() => 0);
    } else if (!springs.running) {
      wasAt = Date.now() / 1000;
      springs.start();
    }
  }

  property FrameAnimation springs: FrameAnimation {
    onTriggered: {
      const now = Date.now() / 1000;
      const dt = Math.min(Math.max(now - root.wasAt, 1 / 240), 1 / 30);
      const k = root.stiffness, c = 2 * root.damping * Math.sqrt(k);
      const g = root.goal, e = root.edge.slice(), v = root.vel.slice();
      let moving = false;
      for (let i = 0; i < g.length; i++) {
        const gv = (g[i] - root.was[i]) / dt;
        // 8 steps a frame: stiff springs stay stable down to 30 fps
        for (let n = 0; n < 8; n++) {
          v[i] += (k * (g[i] - e[i]) + c * (gv - v[i])) * dt / 8;
          e[i] += v[i] * dt / 8;
        }
        if (root.settle && (e[i] - g[i]) * gv > 0) {
          e[i] = g[i];
          v[i] = gv;
        }
        if (i === root.follow || (Math.abs(g[i] - e[i]) < 0.05 && Math.abs(v[i]) < 1)) {
          e[i] = g[i];
          v[i] = 0;
        } else {
          moving = true;
        }
      }
      root.was = g;
      root.wasAt = now;
      root.edge = e;
      root.vel = v;
      if (!moving)
        stop();
    }
  }
}
