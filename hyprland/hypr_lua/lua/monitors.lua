-- monitors.lua
-- Настройка мониторов и привязка рабочих столов

-- LG UltraGear — слева
hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = "1" })

-- Samsung Odyssey G70B — справа (основной)
hl.monitor({ output = "DP-2", mode = "3840x2160@120", position = "2560x0", scale = "1" })

-- Рабочие столы
-- Workspace 11 всегда на LG
hl.workspace_rule({ workspace = "11", monitor = "DP-1", default = true, persistent = true })

-- Workspace 1 и остальные на Samsung
hl.workspace_rule({ workspace = "1", monitor = "DP-2", default = true, persistent = true })
for i = 2, 10 do
    hl.workspace_rule({ workspace = tostring(i), monitor = "DP-2", persistent = true })
end
