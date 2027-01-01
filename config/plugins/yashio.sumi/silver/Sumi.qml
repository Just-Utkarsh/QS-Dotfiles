import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: theme
  property bool installed: true
  Component.onDestruction: installed = false
  // Scope the neutral palette to the bar. Leave the theme, lock screen,
  // launcher and urgent state colours alone.
  Binding {
    when: theme.installed
    target: Commons.Color.bar
    property: "text"
    value: "#e0e0e0"
  }
  Binding {
    when: theme.installed
    target: Commons.Color.bar
    property: "background"
    value: Qt.rgba(0, 0, 0, Commons.Color.pickAlpha("glass.opacity", 0.55))
  }
  Binding {
    when: theme.installed
    target: Style
    property: "cornerRadius"
    value: Math.min(22, Math.max(0, Number(Commons.Color.pick("glass.panel-radius", "13")) || 0))
  }
}
