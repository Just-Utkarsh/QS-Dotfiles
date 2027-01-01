-- Hyprland blurs only painted pixels on the bar and keyboard panels.
hl.layer_rule({ match = { namespace = "^omarchy-bar$" }, blur = true, blur_popups = true, xray = false, ignore_alpha = 0.01 })
hl.layer_rule({ match = { namespace = "^omarchy-keyboard-panel$" }, blur = true, xray = false, ignore_alpha = 0.01 })
hl.layer_rule({ match = { namespace = "^omarchy-menu$" }, blur = true, xray = false, ignore_alpha = 0.01, animation = "fade" })
