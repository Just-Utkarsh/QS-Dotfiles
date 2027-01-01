import QtQuick
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  readonly property bool systemMenu: setting("action", "") === "system"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.systemMenu ? "" : ""
    tooltipText: root.systemMenu ? "System menu" : "Search apps"
    horizontalMargin: 9
    onPressed: function(button) {
      if (!root.bar) return
      if (root.systemMenu) root.bar.run("omarchy-menu toggle system")
      else root.bar.run(button === Qt.RightButton ? "omarchy-menu toggle root" : "omarchy-menu toggle apps")
    }
  }
}
