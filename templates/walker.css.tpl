/* Tema do walker: reaproveita o estilo padrão e só troca as cores. */
@import url("file:///etc/xdg/walker/themes/default/style.css");

@define-color window_bg_color {{ background }};
@define-color accent_bg_color {{ accent }};
@define-color theme_fg_color {{ foreground }};
@define-color error_bg_color {{ red }};
@define-color error_fg_color {{ background }};

.box-wrapper {
  border: 2px solid {{ accent }};
}

child:selected,
child:hover {
  background: {{ selection_background }};
  color: {{ selection_foreground }};
}

.input {
  background: {{ lighter_background }};
  color: {{ foreground }};
  caret-color: {{ accent }};
}
