# Syntax highlighting

# Commands
set -g fish_color_normal '{{colors.surface.default.hex}}'
set -g fish_color_command '{{colors.primary_container.default.hex}}' --bold
set -g fish_color_keyword '{{colors.secondary_container.default.hex}}' --bold
set -g fish_color_quote '{{colors.tertiary_container.default.hex}}'
set -g fish_color_redirection '{{colors.secondary_container.default.hex}}'
set -g fish_color_end '{{colors.error_container.default.hex}}'
set -g fish_color_error '{{colors.error_container.default.hex}}' --bold
set -g fish_color_param '{{colors.surface.default.hex}}'
set -g fish_color_comment '{{colors.outline.default.hex}}' --italic

# Operators
set -g fish_color_operator '{{colors.secondary_container.default.hex}}'
set -g fish_color_escape '{{colors.tertiary_container.default.hex}}'
set -g fish_color_autosuggestion '{{colors.outline.default.hex}}'
set -g fish_color_cancel '{{colors.error_container.default.hex}}'

# Selections
set -g fish_color_selection --background='{{colors.on_primary_container.default.hex}}'
set -g fish_color_cwd '{{colors.primary_container.default.hex}}'
set -g fish_color_user '{{colors.tertiary_container.default.hex}}'
set -g fish_color_host '{{colors.secondary_container.default.hex}}'

# Pager
set -g fish_pager_color_completion '{{colors.surface.default.hex}}'
set -g fish_pager_color_description '{{colors.outline.default.hex}}'
set -g fish_pager_color_prefix '{{colors.primary_container.default.hex}}' --bold
set -g fish_pager_color_progress '{{colors.secondary_container.default.hex}}'
set -g fish_pager_color_secondary '{{colors.on_surface_variant.default.hex}}'

# Prompt
set -gx PROMPT_BG '{{colors.on_primary_container.default.hex}}'
set -gx PROMPT_FG '{{colors.surface.default.hex}}'
set -gx PROMPT_ACCENT '{{colors.primary_container.default.hex}}'
