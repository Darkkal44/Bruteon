set -g fish_greeting

# Colors
if test -f ~/.config/fish/conf.d/matugen_colors.fish
    source ~/.config/fish/conf.d/matugen_colors.fish
end

# Greeting
function fish_greeting
    fastfetch
end

# Reload
function on_colors_update --on-variable MATUGEN_RELOAD
    source ~/.config/fish/conf.d/matugen_colors.fish
end

# Paths
fish_add_path $HOME/.spicetify
fish_add_path $HOME/.local/bin
starship init fish | source



# Music
function mpd
    command mpd $argv >/dev/null 2>&1
    pgrep -x mpd-mpris >/dev/null; or setsid -f mpd-mpris -no-instance >/dev/null 2>&1
end
