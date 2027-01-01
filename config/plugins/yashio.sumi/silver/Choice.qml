import QtQuick
import qs.Commons
import qs.Ui

Button {
  id: button
  color: "transparent"
  borderSpec: Border.none()
  accent: "#f1f1f1"
  layer.enabled: light.level > 0 && visible && GraphicsInfo.api !== GraphicsInfo.Software
  layer.effect: Glow { shadowOpacity: light.level * 0.30 }
  Light {
    id: light
    anchors.fill: parent
    z: -1
    hot: button.hot || button.activeFocus
    current: button.selected || button.active
  }
}
