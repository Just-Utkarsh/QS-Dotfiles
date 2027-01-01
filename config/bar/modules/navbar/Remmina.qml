import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Ui

// Offer a launch action only while the native status icon is unavailable.
BarWidget {
  id: root
  moduleName: "yashio.remmina"
  readonly property bool inTray: {
    for (const item of SystemTray.items.values) {
      if (item && item.status !== Status.Passive &&
          /remmina/i.test([item.id, item.title, item.tooltipTitle, item.icon].join(" "))) return true
    }
    return false
  }
  visible: !inTray
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    tooltipText: "Open Remmina"
    iconComponent: Component {
      Image {
        source: Quickshell.iconPath("org.remmina.Remmina", true) || "file:///usr/share/icons/hicolor/32x32/apps/org.remmina.Remmina.png"
        fillMode: Image.PreserveAspectFit
        smooth: true
      }
    }
    onPressed: function(button) {
      if (button === Qt.LeftButton && root.bar) root.bar.run("remmina")
    }
  }
}
