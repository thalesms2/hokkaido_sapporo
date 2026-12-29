# Cores do tmux (barra de status, painéis, mensagens).
# Carregado por: source-file ~/.config/tmux/theme.conf

# limpa a barra de outro tema (plugins oficiais mudam mais opções que este arquivo)
set -gu status-style
set -gu status-bg
set -gu status-fg
set -gu status-justify
set -gu status-left
set -gu status-left-length
set -gu status-right
set -gu status-right-length
set -gu window-status-format
set -gu window-status-current-format
set -gu window-status-separator
set -gu window-status-style
set -gu window-status-current-style
set -gu window-status-activity-style
set -gu window-status-bell-style
set -gu pane-border-style
set -gu pane-active-border-style
set -gu message-style
set -gu message-command-style
set -gu mode-style
set -gu clock-mode-colour
set -gu display-panes-colour
set -gu display-panes-active-colour
set -gu popup-style
set -gu popup-border-style

set -g status-style "bg={{ dark_background }},fg={{ foreground }}"
set -g status-left-length 40
set -g status-right-length 80

set -g status-left "#[bg={{ accent }},fg={{ background }},bold]  #S #[bg={{ dark_background }},fg={{ accent }}] "
set -g status-right "#[fg={{ muted }}]#{?client_prefix,#[fg={{ yellow }}]󰘳 prefix ,}#[fg={{ dark_foreground }}] %H:%M #[bg={{ lighter_background }},fg={{ foreground }}] #h "

set -g window-status-separator ""
set -g window-status-format "#[fg={{ dark_foreground }}] #I #W#{?window_zoomed_flag, 󰊓,} "
set -g window-status-current-format "#[bg={{ lighter_background }},fg={{ accent }},bold] #I #W#{?window_zoomed_flag, 󰊓,} "
set -g window-status-activity-style "fg={{ yellow }}"
set -g window-status-bell-style "fg={{ red }},bold"

set -g pane-border-style "fg={{ lighter_background }}"
set -g pane-active-border-style "fg={{ accent }}"
set -g display-panes-colour "{{ muted }}"
set -g display-panes-active-colour "{{ accent }}"

set -g message-style "bg={{ lighter_background }},fg={{ foreground }}"
set -g message-command-style "bg={{ lighter_background }},fg={{ yellow }}"
set -g mode-style "bg={{ selection_background }},fg={{ selection_foreground }}"
set -g clock-mode-colour "{{ accent }}"

set -g popup-style "bg={{ background }},fg={{ foreground }}"
set -g popup-border-style "fg={{ accent }}"
