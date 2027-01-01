import QtQuick
import qs.Commons as Commons

// Shared soft ellipse and feathered hairline. No pointer handlers or timers.
Item {
  id: light
  property bool hot: false
  property bool current: false
  property bool vertical: false
  property real level: hot ? 1 : current ? 0.66 : 0
  property real inset: 0
  opacity: level
  visible: opacity > 0
  Behavior on level {
    enabled: Commons.Color.pick("glass.motion", "true") !== "false"
    NumberAnimation { duration: 180; easing.type: Easing.InOutQuad }
  }
  Image {
    anchors.fill: parent
    source: "halo.svg"
    opacity: 0.14
  }
  Rectangle {
    width: light.vertical ? 1 : parent.width
    height: light.vertical ? parent.height : 1
    x: light.vertical ? parent.width - width - light.inset : 0
    y: light.vertical ? 0 : parent.height - height - light.inset
    gradient: Gradient {
      orientation: light.vertical ? Gradient.Vertical : Gradient.Horizontal
      GradientStop { position: 0; color: "#00e5e5e5" }
      GradientStop { position: 0.18; color: "#22e5e5e5" }
      GradientStop { position: 0.50; color: "#96e5e5e5" }
      GradientStop { position: 0.82; color: "#22e5e5e5" }
      GradientStop { position: 1; color: "#00e5e5e5" }
    }
    Image {
      anchors.centerIn: parent
      width: light.vertical ? 10 : parent.width
      height: light.vertical ? parent.height : 10
      source: "halo.svg"
      opacity: 0.10
    }
  }
}
