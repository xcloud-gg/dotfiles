-- xcloud user binds. Loaded from hyprland.lua after the DMS defaults and
-- before dms/binds-user.lua, so binds-user keeps the final say.
-- DMS never rewrites this file; edit it here (or run `xcloud-dots edit`).

hl.bind("SUPER + ALT + H", hl.dsp.exec_cmd("dms ipc call keybinds toggle hyprland"), {
	description = "Keybind cheatsheet",
})
hl.bind("SUPER + ALT + K", hl.dsp.exec_cmd("kitty nvim ~/.config/hypr/dms/binds-user.lua"), {
	description = "Edit user keybinds",
})
