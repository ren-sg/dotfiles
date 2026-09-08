-- autostart.lua
-- Автозагрузка приложений

hl.on("hyprland.start", function ()
    -- Обои
    hl.exec_cmd("swaybg -i /home/qq/Pictures/wp/art-bai-yemeng-pixiv-fantasia.jpg -m fill --output DP-1 &")
    hl.exec_cmd("sleep 0.2 && swaybg -i /home/qq/Pictures/wp/art-fantaziya-paren-ryby-kit.jpg -m fill --output DP-2 &")
    
    -- Фокус при старте
    hl.exec_cmd("sleep 1 && hyprctl dispatch focusmonitor DP-2 &")
    hl.exec_cmd("sleep 1 && hyprctl dispatch workspace 1 &")
    
    -- Основные демоны
    hl.exec_cmd("waybar &")
    -- hl.exec_cmd("hyprpaper &")
    hl.exec_cmd("nm-applet --indicator &")
    hl.exec_cmd("hyprpm reload &")

    -- Запускаем демон hyprexpose с поддержкой управления мышью
    hl.exec_cmd("hyprexpose --allow-mouse &")
    
    -- Утилиты
    hl.exec_cmd("yandex-disk start &")
    hl.exec_cmd("sleep 3 && yandex-disk-indicator &")
    hl.exec_cmd("flameshot &")
    hl.exec_cmd("hypridle &")

    -- MEGA
    hl.exec_cmd("sleep 3 && megasync")
    
    -- DBUS & Environment
    hl.exec_cmd("dbus-update-activation-environment --systemd DISPLAY WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP &")
    hl.exec_cmd("systemctl --user import-environment DISPLAY WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP &")
    hl.exec_cmd("dunst &")
end)
