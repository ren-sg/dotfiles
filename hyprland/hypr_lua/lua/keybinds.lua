-- keybinds.lua
-- Горячие клавиши

local terminal = "kitty"
local browser = "firefox"
local fileManager = "nautilus"
local menu = "rofi -show drun"
local mainMod = "SUPER"

-- Запуск приложений
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd("rofi -show window"))

-- Управление окном
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind("CTRL + mouse:274", hl.dsp.window.close(), { mouse = true })
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
-- Overview режим (сетка рабочих столов)
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("pkill -SIGUSR1 hyprexpose"))

-- Скриншоты
hl.bind("Print", hl.dsp.exec_cmd([[sh -c 'grim -g "$(slurp)" - | swappy -f -']]))
hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd([[sh -c 'grim - | swappy -f -']]))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd([[sh -c 'grim -o DP-2 - | swappy -f -']]))
hl.bind("CTRL + Print", hl.dsp.exec_cmd([[sh -c 'grim -g "$(slurp)" - | wl-copy']]))

-- Фокус (HJKL)
hl.bind(mainMod .. " + h", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + l", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + k", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + j", hl.dsp.focus({ direction = "d" }))

-- Переключение между окнами (Alt+Tab)
-- Нативные методы API
hl.bind("ALT + Tab", hl.dsp.window.cycle_next())
hl.bind("ALT + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }))
hl.bind(mainMod .. " + Tab", hl.dsp.focus({ last = true }))

-- Рабочие столы
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }))

-- Скролл рабочих столов
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Мышь (перемещение и изменение размера)
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Перемещение между мониторами
hl.bind(mainMod .. " + SHIFT + Right", hl.dsp.window.move({ monitor = "+1" }))
hl.bind(mainMod .. " + SHIFT + Left", hl.dsp.window.move({ monitor = "-1" }))

-- Мультимедиа
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Scratchpad
-- Вызов анонимной функции для выполнения нескольких действий синхронно
hl.bind(mainMod .. " + grave", function()
    hl.dispatch(hl.dsp.focus({ monitor = "DP-2" }))
    hl.dispatch(hl.dsp.workspace.toggle_special("scratch"))
end)
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:scratch", follow = false }))
hl.bind(mainMod .. " + CTRL + grave", hl.dsp.window.move({ workspace = "current", follow = true }))

-- Hyprsunset
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("hyprsunset --temperature 3500"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("pkill hyprsunset"))

-- Игры и специфичные бинды
hl.bind("CTRL + ALT + D", hl.dsp.exec_cmd([[sh -c 'hyprctl dispatch pass class:awakened-poe-trade']]))
hl.bind(mainMod .. " + F9", hl.dsp.exec_cmd([[sh -c 'hyprshade on ~/.config/hypr/shaders/poe_hdr_soft.glsl']]))
hl.bind(mainMod .. " + F10", hl.dsp.exec_cmd("hyprshade off"))
