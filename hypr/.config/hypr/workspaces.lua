-- Application-to-workspace rules.
-- Omarchy's default bindings switch workspaces with SUPER + 1..9; these rules
-- send matching app windows directly to the workspace where they belong.
-- Without "silent", opening one of these apps follows focus to its workspace.

-- Browser and communication apps
o.window({ class = "^(google-chrome|Google-chrome)$" }, { workspace = "2" })
o.window({ class = "^folio$" }, { workspace = "4" })
o.window({ class = "^chrome-web\\.whatsapp\\.com__-Default$" }, { workspace = "5" })
o.window({ class = "^(mpv|omaview|chrome-open\\.spotify\\.com__-Default|chrome-youtube\\.com__-Default)$" }, { workspace = "6" })

-- Documents, notes, and office apps
o.window({ class = "^(org\\.gnome\\.Papers|md\\.obsidian\\.Obsidian|libreoffice-(base|calc|draw|impress|math|startcenter|writer))$" }, { workspace = "8" })

-- Games
o.window({ class = "^chrome-www\\.chess\\.com__-Default$" }, { workspace = "9" })
