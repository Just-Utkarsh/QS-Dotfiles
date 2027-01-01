import QtQuick
import qs.Ui
import qs.Commons as Commons
import qs.Commons

BarWidget {
  id: root
  moduleName: "omarchy.menu"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    hasVisualContent: true
    labelVisible: false
    fixedWidth: root.barSize + (root.vertical ? 0 : 3)
    fixedHeight: root.barSize
    tooltipText: "Omarchy menu"
    Item {
      anchors.centerIn: parent
      width: 16
      height: 14
      scale: button.tooltipHovered ? 1.1 : 1
      Behavior on scale {
        enabled: Commons.Color.pick("glass.motion", "true") !== "false"
        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
      }
      Item {
        width: parent.width
        height: 9
        clip: true
        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          width: 13
          height: 13
          radius: 7
          gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint(Commons.Color.accent, Util.alpha(button.foreground, 0.55)) }
            GradientStop { position: 0.8; color: Commons.Color.accent }
          }
        }
      }
      Rectangle { y: 10; width: 16; height: 1; color: button.foreground }
      Rectangle { y: 13; x: 4; width: 8; height: 1; color: button.foreground; opacity: 0.6 }
    }
    onPressed: function(button) {
      if (!root.bar) return
      if (button === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else root.bar.run("omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'")
    }
  }
}
