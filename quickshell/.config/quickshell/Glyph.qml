import QtQuick
import QtQuick.Shapes

// control center icons, drawn like the bar's
Item {
  id: root
  property string name
  property color color: Theme.fg
  // toggles animate their own icon
  property bool on: false
  // gauge needle: 0 saver, 1 balanced, 2 performance
  property real level: 1
  Behavior on level { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }

  property real t: on ? 1 : 0
  Behavior on t { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }

  width: 18
  height: 18

  component Stroke: ShapePath {
    strokeColor: root.color
    strokeWidth: 1.8
    fillColor: "transparent"
    capStyle: ShapePath.RoundCap
    joinStyle: ShapePath.RoundJoin
  }
  component Solid: ShapePath {
    strokeColor: "transparent"
    fillColor: root.color
    fillRule: ShapePath.OddEvenFill
  }
  // media: filled, rounded corners
  component Rounded: ShapePath {
    strokeColor: root.color
    strokeWidth: 1.6
    fillColor: root.color
    joinStyle: ShapePath.RoundJoin
  }

  // settings: appearance, palette with three dots
  Component {
    id: paletteIcon
    Item {
      anchors.fill: parent
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // a round palette, the thumb hole bitten out at the lower right
        Stroke {
          startX: 15.41; startY: 11.82
          PathArc { x: 11.82; y: 15.41; radiusX: 7; radiusY: 7; useLargeArc: true; direction: PathArc.Counterclockwise }
          PathArc { x: 15.41; y: 11.82; radiusX: 2.6; radiusY: 2.6; useLargeArc: true }
        }
      }
      Rectangle { x: 4.94 - 1.1; y: 10.09 - 1.1; width: 2.2; height: 2.2; radius: 1.1; color: root.color }
      Rectangle { x: 5.78 - 1.1; y: 6.3 - 1.1; width: 2.2; height: 2.2; radius: 1.1; color: root.color }
      Rectangle { x: 9.37 - 1.1; y: 4.82 - 1.1; width: 2.2; height: 2.2; radius: 1.1; color: root.color }
      Rectangle { x: 12.64 - 1.1; y: 6.9 - 1.1; width: 2.2; height: 2.2; radius: 1.1; color: root.color }
    }
  }

  // settings: bar and hub, clock
  Component {
    id: clockIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        PathAngleArc { centerX: 9; centerY: 9; radiusX: 7; radiusY: 7; startAngle: 0; sweepAngle: 360 }
      }
      Stroke {
        startX: 9; startY: 5
        PathLine { x: 9; y: 9 }
        PathLine { x: 11.8; y: 10.8 }
      }
    }
  }

  // settings: motion, an eased curve ending in a dot
  Component {
    id: motionIcon
    Item {
      anchors.fill: parent
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          startX: 2.5; startY: 15
          PathCubic { x: 12.5; y: 4.5; control1X: 9; control1Y: 15; control2X: 7; control2Y: 4.5 }
        }
      }
      Rectangle { x: 12.6; y: 2.6; width: 3.8; height: 3.8; radius: 1.9; color: root.color }
    }
  }

  // settings: shortcuts, keyboard
  Component {
    id: keyboardIcon
    Item {
      anchors.fill: parent
      Rectangle { x: 1.6; y: 4; width: 14.8; height: 10; radius: 2.6; color: "transparent"; border.width: 1.8; border.color: root.color }
      Repeater {
        model: 4
        Rectangle { required property int index; x: 4.4 + index * 2.6; y: 6.6; width: 1.6; height: 1.6; radius: 0.8; color: root.color }
      }
      Rectangle { x: 5.8; y: 10; width: 6.4; height: 1.6; radius: 0.8; color: root.color }
    }
  }

  // settings: launcher, four rounded squares
  Component {
    id: gridIcon
    Item {
      anchors.fill: parent
      Repeater {
        model: 4
        Rectangle {
          required property int index
          x: 2 + (index % 2) * 8
          y: 2 + Math.floor(index / 2) * 8
          width: 6
          height: 6
          radius: 1.8
          color: "transparent"
          border.width: 1.6
          border.color: root.color
        }
      }
    }
  }

  // settings: about, info
  Component {
    id: infoIcon
    Item {
      anchors.fill: parent
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          PathAngleArc { centerX: 9; centerY: 9; radiusX: 7; radiusY: 7; startAngle: 0; sweepAngle: 360 }
        }
        Stroke {
          startX: 9; startY: 8.4
          PathLine { x: 9; y: 12.6 }
        }
      }
      Rectangle { x: 7.95; y: 4.6; width: 2.1; height: 2.1; radius: 1.05; color: root.color }
    }
  }

  // bluetooth, struck through when off
  Component {
    id: bluetoothIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        startX: 5; startY: 6
        PathLine { x: 13; y: 12.5 }
        PathLine { x: 9; y: 16 }
        PathLine { x: 9; y: 2 }
        PathLine { x: 13; y: 5.5 }
        PathLine { x: 5; y: 12 }
      }
      Stroke {
        strokeColor: root.t < 0.98 ? root.color : "transparent"
        startX: 2.5; startY: 2.5
        PathLine { x: 2.5 + 13 * (1 - root.t); y: 2.5 + 13 * (1 - root.t) }
      }
    }
  }

  // power profile: gauge
  Component {
    id: gaugeIcon
    Item {
      id: gauge
      anchors.fill: parent
      readonly property real a: (-135 + 45 * root.level) * Math.PI / 180
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          PathAngleArc { centerX: 9; centerY: 10; radiusX: 7; radiusY: 7; startAngle: 135; sweepAngle: 270 }
        }
        Stroke {
          startX: 9; startY: 10
          PathLine { x: 9 + 4.6 * Math.cos(gauge.a); y: 10 + 4.6 * Math.sin(gauge.a) }
        }
      }
      Rectangle { x: 7.2; y: 8.2; width: 3.6; height: 3.6; radius: 1.8; color: root.color }
    }
  }

  // focus: crescent, sets and rises again on toggle
  Component {
    id: moonIcon
    Shape {
      id: moon
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Solid {
        startX: 9; startY: 1.5
        PathArc { x: 9; y: 16.5; radiusX: 7.5; radiusY: 7.5; direction: PathArc.Counterclockwise }
        PathArc { x: 16.4; y: 10; radiusX: 7.5; radiusY: 7.5; direction: PathArc.Counterclockwise }
        PathArc { x: 9; y: 1.5; radiusX: 6.3; radiusY: 6.3 }
      }
      SequentialAnimation {
        id: moonFlip
        ParallelAnimation {
          NumberAnimation { target: moon; property: "scale"; to: 0.3; duration: Theme.quick; easing.type: Easing.InCubic }
          NumberAnimation { target: moon; property: "opacity"; to: 0; duration: Theme.quick }
          NumberAnimation { target: moon; property: "rotation"; to: 40; duration: Theme.quick; easing.type: Easing.InCubic }
        }
        PropertyAction { target: moon; property: "rotation"; value: -40 }
        ParallelAnimation {
          NumberAnimation { target: moon; property: "scale"; to: 1; duration: Theme.base; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
          NumberAnimation { target: moon; property: "opacity"; to: 1; duration: Theme.fast }
          NumberAnimation { target: moon; property: "rotation"; to: 0; duration: Theme.base; easing.type: Easing.OutBack }
        }
      }
      Connections {
        target: root
        function onOnChanged() { if (root.visible) moonFlip.restart(); }
      }
    }
  }

  // awake: cup, steam while on
  Component {
    id: cupIcon
    Item {
      anchors.fill: parent
      Rectangle { x: 2; y: 6.5; width: 10.5; height: 9.5; radius: 2.8; color: root.color }
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          PathAngleArc { centerX: 12.6; centerY: 10.6; radiusX: 2.7; radiusY: 2.7; startAngle: -90; sweepAngle: 180 }
        }
      }
      Repeater {
        model: 2
        Rectangle {
          required property int index
          x: 4.5 + index * 3.8
          y: 1.6 + (1 - root.t)
          width: 1.8
          height: 2.6
          radius: 0.9
          color: root.color
          opacity: root.t
        }
      }
    }
  }

  // night light: the sun rises over the horizon while on
  Component {
    id: sunsetIcon
    Item {
      anchors.fill: parent
      Item {
        width: 18
        height: 14.9
        clip: true
        Shape {
          y: 2.6 * (1 - root.t)
          width: 18
          height: 18
          preferredRendererType: Shape.CurveRenderer
          Solid {
            startX: 3.8; startY: 13.5
            PathArc { x: 14.2; y: 13.5; radiusX: 5.2; radiusY: 5.2 }
            PathLine { x: 3.8; y: 13.5 }
          }
        }
      }
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          startX: 1.5; startY: 15.8
          PathLine { x: 16.5; y: 15.8 }
        }
      }
      Repeater {
        model: 3
        Rectangle {
          required property int index
          width: 1.8; height: 2.4; radius: 0.9
          color: root.color
          x: 9 - width / 2
          y: 2.6
          opacity: Math.max(0, Math.min(1, root.t * 3 - index))
          transform: Rotation { origin.x: 0.9; origin.y: 10.9; angle: -50 + index * 50 }
        }
      }
    }
  }

  // screenshot: camera with a ring lens
  Component {
    id: cameraIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Solid {
        // body
        startX: 4.2; startY: 4.8
        PathLine { x: 5.8; y: 2.8 }
        PathLine { x: 12.2; y: 2.8 }
        PathLine { x: 13.8; y: 4.8 }
        PathLine { x: 14; y: 4.8 }
        PathArc { x: 17; y: 7.8; radiusX: 3; radiusY: 3 }
        PathLine { x: 17; y: 13 }
        PathArc { x: 14; y: 16; radiusX: 3; radiusY: 3 }
        PathLine { x: 4; y: 16 }
        PathArc { x: 1; y: 13; radiusX: 3; radiusY: 3 }
        PathLine { x: 1; y: 7.8 }
        PathArc { x: 4; y: 4.8; radiusX: 3; radiusY: 3 }
        // lens hole
        PathMove { x: 12.6; y: 10.4 }
        PathArc { x: 5.4; y: 10.4; radiusX: 3.6; radiusY: 3.6 }
        PathArc { x: 12.6; y: 10.4; radiusX: 3.6; radiusY: 3.6 }
        // lens
        PathMove { x: 10.8; y: 10.4 }
        PathArc { x: 7.2; y: 10.4; radiusX: 1.8; radiusY: 1.8 }
        PathArc { x: 10.8; y: 10.4; radiusX: 1.8; radiusY: 1.8 }
      }
    }
  }

  // area: four corners
  Component {
    id: areaIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        startX: 2; startY: 6.5
        PathLine { x: 2; y: 4 }
        PathArc { x: 4; y: 2; radiusX: 2; radiusY: 2 }
        PathLine { x: 6.5; y: 2 }
        PathMove { x: 11.5; y: 2 }
        PathLine { x: 14; y: 2 }
        PathArc { x: 16; y: 4; radiusX: 2; radiusY: 2 }
        PathLine { x: 16; y: 6.5 }
        PathMove { x: 16; y: 11.5 }
        PathLine { x: 16; y: 14 }
        PathArc { x: 14; y: 16; radiusX: 2; radiusY: 2 }
        PathLine { x: 11.5; y: 16 }
        PathMove { x: 6.5; y: 16 }
        PathLine { x: 4; y: 16 }
        PathArc { x: 2; y: 14; radiusX: 2; radiusY: 2 }
        PathLine { x: 2; y: 11.5 }
      }
    }
  }

  // screen: a monitor on its stand
  Component {
    id: screenIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        startX: 4; startY: 2.5
        PathLine { x: 14; y: 2.5 }
        PathArc { x: 16.2; y: 4.7; radiusX: 2.2; radiusY: 2.2 }
        PathLine { x: 16.2; y: 10.8 }
        PathArc { x: 14; y: 13; radiusX: 2.2; radiusY: 2.2 }
        PathLine { x: 4; y: 13 }
        PathArc { x: 1.8; y: 10.8; radiusX: 2.2; radiusY: 2.2 }
        PathLine { x: 1.8; y: 4.7 }
        PathArc { x: 4; y: 2.5; radiusX: 2.2; radiusY: 2.2 }
        PathMove { x: 9; y: 13 }
        PathLine { x: 9; y: 15.8 }
        PathMove { x: 5.8; y: 15.8 }
        PathLine { x: 12.2; y: 15.8 }
      }
    }
  }

  // record
  Component {
    id: recordIcon
    Item {
      anchors.fill: parent
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          strokeWidth: 1.3
          PathAngleArc { centerX: 9; centerY: 9; radiusX: 7.6; radiusY: 7.6; startAngle: 0; sweepAngle: 360 }
        }
      }
      Rectangle {
        anchors.centerIn: parent
        anchors.alignWhenCentered: false
        width: 7.6 + 0.6 * root.t
        height: width
        radius: width / 2 * (1 - root.t) + 1.8 * root.t
        color: root.color
      }
    }
  }

  // lock
  Component {
    id: lockIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        startX: 5.6; startY: 9.5
        PathLine { x: 5.6; y: 6.4 }
        PathArc { x: 12.4; y: 6.4; radiusX: 3.4; radiusY: 3.4 }
        PathLine { x: 12.4; y: 9.5 }
      }
      Solid {
        startX: 5.6; startY: 8.2
        PathLine { x: 12.4; y: 8.2 }
        PathArc { x: 15; y: 10.8; radiusX: 2.6; radiusY: 2.6 }
        PathLine { x: 15; y: 14.4 }
        PathArc { x: 12.4; y: 17; radiusX: 2.6; radiusY: 2.6 }
        PathLine { x: 5.6; y: 17 }
        PathArc { x: 3; y: 14.4; radiusX: 2.6; radiusY: 2.6 }
        PathLine { x: 3; y: 10.8 }
        PathArc { x: 5.6; y: 8.2; radiusX: 2.6; radiusY: 2.6 }
        // keyhole
        PathMove { x: 8.1; y: 11.9 }
        PathArc { x: 9.9; y: 11.9; radiusX: 0.9; radiusY: 0.9 }
        PathLine { x: 9.9; y: 13.3 }
        PathArc { x: 8.1; y: 13.3; radiusX: 0.9; radiusY: 0.9 }
        PathLine { x: 8.1; y: 11.9 }
      }
    }
  }

  // lock, outlined
  Component {
    id: lockLineIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        startX: 5.6; startY: 8.6
        PathLine { x: 5.6; y: 6.4 }
        PathArc { x: 12.4; y: 6.4; radiusX: 3.4; radiusY: 3.4 }
        PathLine { x: 12.4; y: 8.6 }
        PathMove { x: 6; y: 8.6 }
        PathLine { x: 12; y: 8.6 }
        PathArc { x: 14.4; y: 11; radiusX: 2.4; radiusY: 2.4 }
        PathLine { x: 14.4; y: 14.2 }
        PathArc { x: 12; y: 16.6; radiusX: 2.4; radiusY: 2.4 }
        PathLine { x: 6; y: 16.6 }
        PathArc { x: 3.6; y: 14.2; radiusX: 2.4; radiusY: 2.4 }
        PathLine { x: 3.6; y: 11 }
        PathArc { x: 6; y: 8.6; radiusX: 2.4; radiusY: 2.4 }
        PathMove { x: 9; y: 11.6 }
        PathLine { x: 9; y: 13.6 }
      }
    }
  }

  // bell
  Component {
    id: bellIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        startX: 5.2; startY: 12.8
        PathLine { x: 5.2; y: 8.6 }
        PathArc { x: 12.8; y: 8.6; radiusX: 3.8; radiusY: 3.8 }
        PathLine { x: 12.8; y: 12.8 }
        PathMove { x: 3.8; y: 12.8 }
        PathLine { x: 14.2; y: 12.8 }
        PathMove { x: 7.6; y: 15.2 }
        PathArc { x: 10.4; y: 15.2; radiusX: 1.4; radiusY: 1.4; direction: PathArc.Counterclockwise }
        PathMove { x: 9; y: 3.4 }
        PathLine { x: 9; y: 4.8 }
      }
    }
  }

  // media
  Component {
    id: playIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Rounded {
        startX: 6.8; startY: 5
        PathLine { x: 13.6; y: 9 }
        PathLine { x: 6.8; y: 13 }
        PathLine { x: 6.8; y: 5 }
      }
    }
  }
  Component {
    id: pauseIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Rounded {
        startX: 5.8; startY: 4.8
        PathLine { x: 7; y: 4.8 }
        PathLine { x: 7; y: 13.2 }
        PathLine { x: 5.8; y: 13.2 }
        PathLine { x: 5.8; y: 4.8 }
        PathMove { x: 11; y: 4.8 }
        PathLine { x: 12.2; y: 4.8 }
        PathLine { x: 12.2; y: 13.2 }
        PathLine { x: 11; y: 13.2 }
        PathLine { x: 11; y: 4.8 }
      }
    }
  }
  Component {
    id: nextIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Rounded {
        startX: 2.8; startY: 5.4
        PathLine { x: 8.4; y: 9 }
        PathLine { x: 2.8; y: 12.6 }
        PathLine { x: 2.8; y: 5.4 }
        PathMove { x: 9.6; y: 5.4 }
        PathLine { x: 15.2; y: 9 }
        PathLine { x: 9.6; y: 12.6 }
        PathLine { x: 9.6; y: 5.4 }
      }
    }
  }
  Component {
    id: prevIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Rounded {
        startX: 15.2; startY: 5.4
        PathLine { x: 9.6; y: 9 }
        PathLine { x: 15.2; y: 12.6 }
        PathLine { x: 15.2; y: 5.4 }
        PathMove { x: 8.4; y: 5.4 }
        PathLine { x: 2.8; y: 9 }
        PathLine { x: 8.4; y: 12.6 }
        PathLine { x: 8.4; y: 5.4 }
      }
    }
  }

  // weather
  Component {
    id: cloudIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke { PathSvg { path: "M5.5 14.5 h7.5 a3.2 3.2 0 0 0 0.4 -6.4 a4.6 4.6 0 0 0 -8.8 1.6 a2.4 2.4 0 0 0 0.9 4.8 z" } }
    }
  }
  Component {
    id: rainIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke { PathSvg { path: "M5.5 11.5 h7.5 a3.2 3.2 0 0 0 0.4 -6.4 a4.6 4.6 0 0 0 -8.8 1.6 a2.4 2.4 0 0 0 0.9 4.8 z M7 14 l-1 2.5 M10 14 l-1 2.5 M13 14 l-1 2.5" } }
    }
  }
  Component {
    id: stormIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke { PathSvg { path: "M5.5 11.5 h7.5 a3.2 3.2 0 0 0 0.4 -6.4 a4.6 4.6 0 0 0 -8.8 1.6 a2.4 2.4 0 0 0 0.9 4.8 z M10 13 l-2 3 h2.5 l-1.5 2" } }
    }
  }
  Component {
    id: snowIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke { PathSvg { path: "M5.5 11.5 h7.5 a3.2 3.2 0 0 0 0.4 -6.4 a4.6 4.6 0 0 0 -8.8 1.6 a2.4 2.4 0 0 0 0.9 4.8 z M7 15 v0.1 M10 16 v0.1 M13 15 v0.1" } }
    }
  }
  Component {
    id: fogIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke { PathSvg { path: "M3 6 h12 M3 9.5 h12 M5 13 h8" } }
    }
  }

  Component {
    id: dropIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke { PathSvg { path: "M9 2.5 C7 5 4.5 8.2 4.5 11.2 a4.5 4.5 0 0 0 9 0 C13.5 8.2 11 5 9 2.5 z" } }
    }
  }

  // timer
  Component {
    id: timerIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        PathAngleArc { centerX: 9; centerY: 10.2; radiusX: 6; radiusY: 6; startAngle: 0; sweepAngle: 360 }
        PathMove { x: 9; y: 10.2 }
        PathLine { x: 9; y: 7 }
        PathMove { x: 7.2; y: 2.4 }
        PathLine { x: 10.8; y: 2.4 }
      }
    }
  }

  // power
  Component {
    id: powerIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        PathAngleArc { centerX: 9; centerY: 10; radiusX: 6.4; radiusY: 6.4; startAngle: -55; sweepAngle: 290 }
        PathMove { x: 9; y: 2.2 }
        PathLine { x: 9; y: 9 }
      }
    }
  }

  // microphone, struck through when muted
  Component {
    id: micIcon
    Item {
      anchors.fill: parent
      Rectangle { x: 6; y: 1.5; width: 6; height: 9.5; radius: 3; color: root.color }
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          PathAngleArc { centerX: 9; centerY: 8; radiusX: 5; radiusY: 5; startAngle: 0; sweepAngle: 180 }
        }
        Stroke {
          startX: 9; startY: 13
          PathLine { x: 9; y: 16 }
        }
        Stroke {
          strokeColor: root.t > 0.02 ? root.color : "transparent"
          startX: 2.5; startY: 2.5
          PathLine { x: 2.5 + 13 * root.t; y: 2.5 + 13 * root.t }
        }
      }
    }
  }

  // speaker, as in the osd; on = muted
  Component {
    id: speakerIcon
    Item {
      anchors.fill: parent
      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Solid {
          startX: 2; startY: 7
          PathLine { x: 5; y: 7 }
          PathLine { x: 9; y: 3.5 }
          PathLine { x: 9; y: 14.5 }
          PathLine { x: 5; y: 11 }
          PathLine { x: 2; y: 11 }
          PathLine { x: 2; y: 7 }
        }
      }
      Shape {
        anchors.fill: parent
        opacity: 1 - root.t
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          PathAngleArc { centerX: 9; centerY: 9; radiusX: 3.5; radiusY: 3.5; startAngle: -45; sweepAngle: 90 }
        }
        Stroke {
          PathAngleArc { centerX: 9; centerY: 9; radiusX: 6.8; radiusY: 6.8; startAngle: -45; sweepAngle: 90 }
        }
      }
      Shape {
        anchors.fill: parent
        opacity: root.t
        preferredRendererType: Shape.CurveRenderer
        Stroke {
          startX: 11.6; startY: 6.6
          PathLine { x: 16.4; y: 11.4 }
          PathMove { x: 16.4; y: 6.6 }
          PathLine { x: 11.6; y: 11.4 }
        }
      }
    }
  }

  // brightness: sun, as in the osd
  Component {
    id: sunIcon
    Item {
      anchors.fill: parent
      Rectangle {
        anchors.centerIn: parent
        anchors.alignWhenCentered: false
        width: 7; height: 7; radius: 3.5
        color: root.color
      }
      Repeater {
        model: 8
        Rectangle {
          required property int index
          width: 1.8; height: 3; radius: 0.9
          color: root.color
          x: 9 - width / 2
          y: 0.5
          transform: Rotation { origin.x: 0.9; origin.y: 8.5; angle: index * 45 }
        }
      }
    }
  }

  // log out: door and arrow
  Component {
    id: logoutIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        startX: 8; startY: 3
        PathLine { x: 5.2; y: 3 }
        PathArc { x: 3.6; y: 4.6; radiusX: 1.6; radiusY: 1.6; direction: PathArc.Counterclockwise }
        PathLine { x: 3.6; y: 13.4 }
        PathArc { x: 5.2; y: 15; radiusX: 1.6; radiusY: 1.6; direction: PathArc.Counterclockwise }
        PathLine { x: 8; y: 15 }
        PathMove { x: 8.4; y: 9 }
        PathLine { x: 15.4; y: 9 }
        PathMove { x: 12.4; y: 6 }
        PathLine { x: 15.4; y: 9 }
        PathLine { x: 12.4; y: 12 }
      }
    }
  }

  // reboot: circular arrow
  Component {
    id: rebootIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Stroke {
        PathAngleArc { centerX: 9; centerY: 9.6; radiusX: 6.2; radiusY: 6.2; startAngle: -60; sweepAngle: -300 }
      }
      Solid {
        startX: 12.1; startY: 1.6
        PathLine { x: 13.9; y: 5.9 }
        PathLine { x: 9.4; y: 5.6 }
        PathLine { x: 12.1; y: 1.6 }
      }
    }
  }

  // chevron
  Component {
    id: chevronIcon
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: root.color
        strokeWidth: 1.6
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        startX: 7.5; startY: 5
        PathLine { x: 11.5; y: 9 }
        PathLine { x: 7.5; y: 13 }
      }
    }
  }

  Loader {
    anchors.fill: parent
    sourceComponent: ({ bluetooth: bluetoothIcon, gauge: gaugeIcon, moon: moonIcon, cup: cupIcon, sunset: sunsetIcon, camera: cameraIcon, record: recordIcon, area: areaIcon, screen: screenIcon, lock: lockIcon, lockLine: lockLineIcon, power: powerIcon, bell: bellIcon, timer: timerIcon, cloud: cloudIcon, rain: rainIcon, storm: stormIcon, snow: snowIcon, fog: fogIcon, drop: dropIcon, play: playIcon, pause: pauseIcon, next: nextIcon, prev: prevIcon, mic: micIcon, speaker: speakerIcon, sun: sunIcon, chevron: chevronIcon, logout: logoutIcon, reboot: rebootIcon, palette: paletteIcon, clock: clockIcon, motion: motionIcon, keyboard: keyboardIcon, info: infoIcon, grid: gridIcon })[root.name] ?? null
  }
}
