import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Keep the original window, keyboard focus, click forwarding and anchor logic.
KeyboardPanel {
  id: frame
  default property alias bodyItems: body.data
  Item {
    id: body
    anchors.fill: parent
    property real clarity: 1
    transform: Translate { y: (1 - body.clarity) * Style.space(5) }
    opacity: clarity
    layer.enabled: reveal.running && GraphicsInfo.api !== GraphicsInfo.Software
    layer.effect: MultiEffect { blurEnabled: true; blurMax: 12; blur: 0.5 * (1 - body.clarity) }
    Connections {
      target: frame
      function onOpenChanged() {
        if (frame.open && Commons.Color.pick("glass.motion", "true") !== "false") reveal.restart()
        else { reveal.stop(); body.clarity = 1 }
      }
    }
    NumberAnimation {
      id: reveal
      target: body; property: "clarity"
      from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic
    }
  }
}
