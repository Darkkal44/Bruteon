# Syntax highlighting

# Commands
set -g fish_color_normal '{{colors.on_surface.default.hex}}'
set -g fish_color_command '{{colors.primary.default.hex}}' --bold
set -g fish_color_keyword '{{colors.secondary.default.hex}}' --bold
set -g fish_color_quote '{{colors.tertiary.default.hex}}'
set -g fish_color_redirection '{{colors.secondary.default.hex}}'
set -g fish_color_end '{{colors.error.default.hex}}'
set -g fish_color_error '{{colors.error.default.hex}}' --bold
set -g fish_color_param '{{colors.on_surface.default.hex}}'
set -g fish_color_comment '{{colors.outline.default.hex}}' --italic

# Operators
set -g fish_color_operator '{{colors.secondary.default.hex}}'
set -g fish_color_escape '{{colors.tertiary.default.hex}}'
set -g fish_color_autosuggestion '{{colors.outline.default.hex}}'
set -g fish_color_cancel '{{colors.error.default.hex}}'

# Selections
set -g fish_color_selection --background='{{colors.primary_container.default.hex}}'
set -g fish_color_cwd '{{colors.primary.default.hex}}'
set -g fish_color_user '{{colors.tertiary.default.hex}}'
set -g fish_color_host '{{colors.secondary.default.hex}}'

# Pager
set -g fish_pager_color_completion '{{colors.on_surface.default.hex}}'
set -g fish_pager_color_description '{{colors.outline.default.hex}}'
set -g fish_pager_color_prefix '{{colors.primary.default.hex}}' --bold
set -g fish_pager_color_progress '{{colors.secondary.default.hex}}'
set -g fish_pager_color_secondary '{{colors.surface_container_high.default.hex}}'

# Prompt
set -gx PROMPT_BG '{{colors.primary_container.default.hex}}'
set -gx PROMPT_FG '{{colors.on_surface.default.hex}}'
set -gx PROMPT_ACCENT '{{colors.primary.default.hex}}'
