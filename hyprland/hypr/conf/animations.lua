-- Chuyển động mô phỏng vật lý lò xo của macOS: tăng tốc nhanh, hãm mềm.
hl.config({ animations = { enabled = true, workspace_wraparound = false } })

hl.curve("macos",     { type = "bezier", points = { {0.22, 1},   {0.36, 1} } })
hl.curve("macosOut",  { type = "bezier", points = { {0.4, 0},    {1, 1}    } }) -- đóng cửa sổ
hl.curve("linear",    { type = "bezier", points = { {0, 0},      {1, 1}    } })
hl.curve("quick",     { type = "bezier", points = { {0.15, 0},   {0.1, 1}  } })

hl.animation({ leaf = "global",        enabled = true, speed = 6,   bezier = "macos" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4,   bezier = "macos",    style = "popin 85%" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4,   bezier = "macos",    style = "popin 85%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2.5, bezier = "macosOut", style = "popin 85%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4,   bezier = "macos" })
hl.animation({ leaf = "border",        enabled = true, speed = 5,   bezier = "macos" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3,   bezier = "quick" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 2,   bezier = "macosOut" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.5, bezier = "macos" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3.5, bezier = "macos",    style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2,   bezier = "macosOut", style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 4,   bezier = "macos",    style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, bezier = "macos",   style = "slidevert" })
