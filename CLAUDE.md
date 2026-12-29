# hokkaido_sapporo

Shell Quickshell + sistema de temas integrado para o Hyprland do usuário (Arch Linux). Comando: **`hsapporo`**.
Projeto derivado de um projeto MIT ("upstream"); todo código portado é lido, entendido e reescrito.

- Plano completo, fases e decisões detalhadas: `PLANO.md` (fica **fora do git**, só local).
- Contexto do sistema e mapa de tudo que foi modificado: skill global **`arch`**.
- Criar tema novo: skill global **`hsapporo-theme`**.
- As skills ficam no projeto **`~/gh/kanto_kiryu/skills/`** e são instaladas em `~/.claude/skills/` com `npm run install:skill`. Editar lá, nunca direto em `~/.claude/skills/`.

## Regras (obrigatórias)

1. **Nenhuma config existente do usuário muda sem aprovação explícita** — arquivo a arquivo, com backup `.bak` e diff mostrado antes. Vale para `~/.config/*`, o repo do Neovim (`thalesms2/nvim.dotfiles`), o `~/gh/hokkaido_kushiro` e qualquer arquivo de sistema.
2. **Nada é instalado sem aprovação.** Mudanças com sudo (`/etc/...`, serviços de sistema) também pedem aprovação, uma a uma.
3. Quando o usuário pedir para "colocar no planejamento", **só editar o `PLANO.md`** — não executar.
4. Arquivos gerados levam o cabeçalho `gerado pelo hokkaido_sapporo — não editar`. **Arquivo sem esse cabeçalho nunca é sobrescrito**: avisar e parar.
5. Troca de tema atômica: renderizar em `~/.cache/hokkaido_sapporo/next/`, validar, depois `mv` por arquivo. Todo comando que escreve tem `--dry-run`.
6. **Nenhuma referência ao nome do upstream** em código, comandos, caminhos, IPC, textos ou ícones. Única exceção: o aviso de copyright em `LICENSE`/`THIRD_PARTY_NOTICES`. O hook de pre-commit roda a verificação. Nos docs, chamar de "upstream".
7. Cada arquivo gerado fica **dentro da pasta de config do próprio app**, no formato nativo dele (sem pasta central de tema). A config do app recebe só uma linha de include, uma vez, com aprovação.
8. **Fonte de verdade = o sistema instalado** (arquivos reais, sem links): configs em `~/.config` (`quickshell/hokkaido_sapporo/`, `hypr/conf/{clipboard,shell}.lua`, `systemd/user/*.service`) e código em `~/.local/share/hokkaido_sapporo/` (bin, lib, themes, templates, appliers, pam, nvim). **Editar lá.** O repo é o material para instalar num Arch zerado: `tools/install.sh` copia repo → sistema (não sobrescreve arquivo diferente sem `--force`; registro em `~/.local/state/hokkaido_sapporo/install.list`, `--uninstall`). Depois de mudar o sistema, `tools/collect.sh` traz de volta para o repo (para o usuário commitar). Os únicos links são os `*.target.wants/` que o `systemctl enable` cria.

## Estrutura

```
bin/hsapporo            CLI único com subcomandos (bash, dispatcher)
lib/                    código compartilhado (lib/clipboard/clipboard.py, lib/theme/render.sh…)
shell/                  config Quickshell (instalada em ~/.config/quickshell/hokkaido_sapporo; qs -c hokkaido_sapporo)
themes/<nome>/          colors.toml + backgrounds/
templates/*.tpl         um template por app
appliers/<app>.sh       aplica o tema ao vivo em cada app
nvim/                   colorscheme hokkaido_sapporo + motor de highlights (vai para o repo nvim na fase 6)
hypr/                   arquivos Lua que viram ~/.config/hypr/conf/*.lua
systemd/                units de usuário
tools/                  rebrand.sh, upstream-diff.sh, check-names.sh, hooks/pre-commit, lib/upstream.sh
```

Lugares no sistema: código `~/.local/share/hokkaido_sapporo/` (cópia real), shell `~/.config/quickshell/hokkaido_sapporo/`, config `~/.config/hokkaido_sapporo/hokkaido_sapporo.toml`, temas do usuário `~/.config/hokkaido_sapporo/themes/`, estado `~/.local/state/hokkaido_sapporo/`, cache `~/.cache/hokkaido_sapporo/`.

## Decisões tomadas (12–13/11/2026)

**Ferramentas**
- Shell assume: barra, painéis, notificações (swaync sai), lock (`SUPER+ESCAPE`, PAM em `pam/hokkaido_sapporo-lock` do repo), polkit, OSD, clipboard, toggles, wallpaper (modo shell).
- **walker continua como launcher, de vez** — o shell não tem launcher próprio.
- **pyprland** fica com scratchpads/zoom (`SUPER+A` → `pavucontrol`, `SUPER+SHIFT+Z`, `SUPER+TAB` com engine walker).
- Rede: **NetworkManager** (migrar do systemd-networkd, com plano de volta). Bluetooth: **fora** (sem hardware).
- Brilho: **ddcutil** (+ `i2c-dev`). Night light: **hyprsunset**. Gravação: **gpu-screen-recorder**. Idle pelo shell (sem hypridle).
- Qt/Dolphin: **qt6ct + kdeglobals** (cores completas).
- Descartados: kanshi, rofi, cliphist, hyprpaper.
- `SUPER+E` → `ghostty -e spf` (superfile), nautilus como alternativa comentada.

**Temas**
- Renderizador em **bash + awk**. Tema `auto` via matugen.
- tmux **segue o tema com a barra OFICIAL quando existe** (`hsapporo theme tmux-official`, `lib/theme/tmux_official.py` → `<tema>/tmux.conf`): rose-pine* roda `rose-pine/tmux` (clonado em `~/.local/share/hokkaido_sapporo/vendor/tmux/rose-pine`, variante main/moon/dawn); catppuccin* roda o catppuccin-tmux do usuário (o `catppuccin` embutido = macchiato, os outros com o sabor do nome); tokyonight, nightfox, onedarkpro, cyberdream, teide, nightfly e moonfly têm o arquivo oficial dos extras do plugin do Neovim **copiado** para o tema. 36 temas. Todo tmux.conf (e o template genérico) começa com `set -gu` das opções de barra, para trocar de tema limpo. Sem barra oficial = template genérico com as cores do tema. O `from-nvim` roda o `tmux-official` no fim. `source-file theme.conf` fica **depois** do `run tpm`.
- Tema pode trazer um arquivo pronto por app: `themes/<tema>/<template sem .tpl>` substitui o template.
- Neovim: tema `hokkaido_sapporo` dentro do Themify; paleta em `~/.local/state/nvim/hokkaido_sapporo/palette.lua`.

**Wallpaper híbrido** — `[wallpaper] mode = "engine" | "shell"`, alternável por toggle.
- `engine`: `linux-wallpaperengine` via `wallpaperengine-daemon` (`~/gh/hokkaido_kushiro`), que ganha config `wallpaper.toml`, `list --json`, `set <id> [--monitor]`, reload sem reiniciar, serviço systemd. Pode usar crates externas.
- `shell`: plugin background do shell, wallpaper por tema.

**Funcionalidades (fase 5)**: lembretes, notices, OCR (`tesseract` por+eng, `SUPER+CTRL+Print`), ditado (**Voxtype**, modelo `large-v3-turbo` na GPU, `ALT+SPACE`), toggles (`SUPER+CTRL+O`).
**Extras (fase 5b)**: painel tailscale, painel clima, seletor de wallpaper. Fora: speedtest, elsewhen, QR wi-fi, dropbox, agents, dock.

**Atalhos**
- Clipboard: `SUPER+C/V/X` universais, `SUPER+CTRL+V` histórico; selecionar tudo **desligado** (`SUPER+A` é do pypr). `SUPER+V` fica sem bind entre a fase L e a fase 4.
- Conflitos com o upstream: `SUPER+CTRL+L` e `SUPER+CTRL+H` continuam **do usuário** (mover para monitor).

## Ambiente

Hyprland 0.57 com config em **Lua** (`~/.config/hypr/hyprland.lua` + `conf/*.lua`, API `hl.*`; testar com `hyprctl eval`, que não devolve valores — escrever em arquivo para inspecionar). Plugin split-monitor-workspaces. 4 monitores (`conf/monitor.lua` + `hyprmoncfg`), KVM. Quickshell 0.3.2. Python 3.14. NVIDIA RTX 4060 Ti. uwsm.

Quickshell: imports `qs.Commons`, `qs.Ui`, `qs.services`. Atribuir propriedades de singleton com `root.x`. Alias não alcança item dentro de `LazyLoader` — usar `visible`. Filho de `Row` com tamanho do próprio Row causa loop de polish. `top` é propriedade FINAL de Item (não usar como nome). Hyprland 0.57 Lua: dispatch é `hl.dsp.focus({ workspace = "6" })`. `qs kill -c hokkaido_sapporo` encerra instâncias de teste. Singleton não pode se chamar `State` (conflita com QtQuick). `qs ipc call <alvo> show` conflita com o subcomando `show` do `qs` — usar `toggle` ou `--`.

## Estado atual

- **Fase 0 concluída (13/11/2026)**: repo git (`main`, hooks em `tools/hooks` via `core.hooksPath`), upstream clonado em `~/gh/hokkaido_sapporo-upstream` (raso, fixado em `ac6cb9c`; `--fetch`/`git fetch --deepen` para ter histórico), `tools/` prontos, `THIRD_PARTY_NOTICES` com o aviso MIT.
- **Fase L concluída (13/11/2026)**: autostart/binds limpos, pyprland configurado e rodando, polkit provisório ativo, pacotes instalados (pyprland, qt6ct, pavucontrol, nautilus, satty), rede migrada para NetworkManager, ddcutil + i2c-dev (DDC ok em HDMI-A-1, DP-1, HDMI-A-2; DP-2 não responde). Detalhes e reversão: skill `arch`.
- **Fase 1 completa (13/11/2026)**: motor (`lib/theme/theme.sh`, `palette.awk` idêntica ao upstream nos 23 temas, `render.awk`, `targets.tsv`, 14 templates, appliers, colorscheme em `nvim/`) + `hsapporo theme from-image` (matugen 4.2, `lib/theme/from_image.py`) e app `shell` (`templates/shell-theme.toml.tpl`). Chrome (opcional, sudo) não feito.
- **Fase 6 parcial feita (13/11/2026)**: tema `catppuccin`, 14 apps habilitados em `~/.config/hokkaido_sapporo/hokkaido_sapporo.toml`; linhas de include em hyprland.lua, ghostty, tmux; configs novas (kitty, btop, gtk 3/4, qt6ct, fcitx5 classicui, walker); colorscheme copiado para o repo nvim + entrada no Themify. Lista e reversão: skill `arch`. Claude Code: o usuário escolhe o tema em `/theme`.
- **Fase 2 feita (13/11/2026)**: `shell/shell.qml` (plugins + socket IPC + alvos `shell`/`theme`), `shell/Commons/` (Paths, Toml, Util, Theme ao vivo, Style, Config, IpcRegistry, ShellIpc), `shell/services/PluginRegistry.qml` (`plugins/<id>/manifest.json`), `shell/Ui/` (Label, Icon, Button, IconButton, Toggle, Slider, Separator, Card, TextField, OverlayPanel), plugins `clipboard` (protótipo, desligado) e `gallery` (desligado). CLI `hsapporo shell` (`lib/shell/client.py`, socket em `$XDG_RUNTIME_DIR/hokkaido_sapporo/`, fallback `qs ipc`). Instalado por `tools/install.sh`.
- **Fase 3 feita (13/11/2026)**: plugin `bar` (ligado por padrão) — uma barra por monitor: workspaces do monitor (split-monitor-workspaces, numeração local 1..5, `workspace.activate()`), título da janela ativa (no monitor com foco), relógio pt-BR, tray, layout de teclado, microfone (só se houver entrada), volume, brilho DDC (só monitores com DDC), rede, energia. Painéis (`BarPopup`): áudio, rede, relógio/calendário + mídia MPRIS, energia (perfis + sessão com confirmação), monitores (só leitura + brilho). Serviços em `shell/services/`: Audio (PipeWire, filtra por `media.class`), Network (nmcli + `nmcli monitor`), Brightness (ddcutil com fila e debounce), Power (powerprofilesctl, systemctl, `uwsm stop`), KeyboardLayout. IPC `hsapporo shell bar toggle <painel>`. Config `[bar] monitors = […]`, `hide = […]` no `shell.toml`.
- **Fase 4 feita (13/11/2026)**: plugins `notifications` (servidor D-Bus + avisos + histórico/"não perturbe" no sino da barra; assume sozinho quando o swaync sai), `osd` (volume, mudo, microfone, brilho), `polkit` (assume quando o polkit-kde sai), `lock` (`hsapporo shell lock lock|preview|test N`; PAM em `pam/hokkaido_sapporo-lock` via `PamContext.configDirectory` — **sem /etc/pam.d**, só `pam_unix`), `clipboard` (ligado; `hsapporo clipboard menu` usa `hsapporo shell`; unit `hokkaido_sapporo-clipboard.service`), `background` (desenha no modo shell), `wallpaper-picker` (`hsapporo wallpaper pick`). Barra: sino, gravação (`hsapporo shell recorder toggle`, gpu-screen-recorder → `~/Vídeos/Gravações`), atualizações (checkupdates + `yay -Qua`), "Bloquear" no painel de energia. `hsapporo wallpaper current|mode|toggle|list|set|pick` (`lib/wallpaper/wallpaper.py`) com `~/.config/hokkaido_sapporo/wallpaper.toml`.
- **Daemon novo do wallpaper aplicado (13/11/2026, aprovado)**: `~/gh/hokkaido_kushiro` 0.2.0 (sem commit) lê `wallpaper.toml`, recarrega sozinho (2 s, só monitores que mudaram), `mode = "shell"` para tudo, `list --json`, `set`, `current`. Binário em `~/.local/bin` (backup `.bak-hsapporo-20261113`). Testado ao vivo: troca por monitor.
- **Fase 5 feita (13/11/2026)**: OCR testado (por+eng, acentos ok); ditado configurado mas **sem microfone conectado** (nenhuma entrada no PipeWire), então não testado de verdade:
  - Toggles: `hsapporo toggle [nome] [toggle|on|off|status]`, `hsapporo toggle-enabled` (`lib/toggle/toggle.sh`; flags em `~/.local/state/hokkaido_sapporo/toggles/`; nightlight = unit transitória `hsapporo-nightlight` com hyprsunset; gaps/animations/transparency via `hyprctl eval hl.config`, guardando o valor anterior em `.<nome>.saved`). Shell: serviço `Toggles` (FolderListModel na pasta), menu `hsapporo shell toggles menu`, indicadores na barra, "não perturbe" = toggle `dnd`, toggle `bar` some com as barras.
  - Idle: plugin `idle` (IdleMonitor; `[idle] lock/screen-off/suspend` no `shell.toml`) — **lock e tela vêm desligados (0)** até o usuário validar o lock; o comando de DPMS do Hyprland Lua não foi confirmado (`screen-off-cmd` configurável).
  - Lembretes: `hsapporo reminder <tempo> <msg>|list|cancel|clear|new` (`lib/reminder/reminder.py`; `systemd-run --user --on-active` units `hsapporo-reminder-<id>`; estado em `~/.local/state/hokkaido_sapporo/reminders/`). Shell: criador, indicador e painel na barra.
  - Navegação de notificações pelo walker: `hsapporo notifications menu` (`lib/notifications/notifications.py`, `walker --dmenu --index`; IPC `notifications list` (JSON) / `act <id> <default|focus|dismiss|code|ação>`), atalho `SUPER+CTRL+N` em `hypr/shell.lua`. Testado: ação de botão chega ao app, dispensar funciona, filtro do walker mantém o índice.
  - Notices: botão "Copiar código" (2FA; `wl-copy --sensitive`, limpa em 1 min), clique leva à janela do app, histórico agrupado por app e de 1 dia, `notifications restore`, `hsapporo notice time|battery`.
  - `hsapporo capture text|record` (OCR com tesseract `por+eng`, `[capture] ocr-lang`), `hsapporo dictation start|stop|toggle|status` (backends em `lib/dictation/backends/`, padrão `voxtype`, `defaults.toml`). Indicador: **só o OSD nativo do voxtype** (decidido). Toggle `dictation` liga/desliga o `voxtype.service` (~1,6 GB de VRAM com o modelo carregado); com ele desligado o ditado avisa "Ditado desligado".
  - Atalhos prontos em `hypr/shell.lua` (não instalado; fase 6). `hypr/clipboard.lua` usa `~/.local/bin/hsapporo`.
- Voxtype: pacote `voxtype-cuda` (binário com CUDA ativo), config `~/.config/voxtype/config.toml` (cópia de `/etc/voxtype/config.toml` com `model = "large-v3-turbo"`, `language = "auto"`; hotkey próprio desligado), modelo baixado com `voxtype setup --download --model large-v3-turbo`. Serviço `voxtype.service` (do pacote) não habilitado — fase 6.
- Fora por enquanto: vídeo no fundo do modo shell, emojis.
- Testes que tocam o swaync/polkit-kde: script que para (`pkill -x swaync`, `pkill -x polkit-kde-auth`) e religa no `trap EXIT` — **nunca `pkill -f` com o nome no próprio comando** (mata o shell do teste). Nunca bloquear a tela de verdade nos testes (sem senha para destravar): usar `lock preview`.
- **Fase 6 feita (13/11/2026, aprovada item a item)**: `hyprland.lua` ganhou `require("conf.clipboard")` e `require("conf.shell")` (arquivos instalados de `hypr/clipboard.lua` e `hypr/shell.lua`); `binds.lua`: SUPER+ESCAPE do hyprlock comentado; `autostart.lua`: hyprpaper, swaync e polkit-kde comentados; `hokkaido_sapporo-shell.service`, `hokkaido_sapporo-clipboard.service` e `wallpaperengine-daemon.service` (unit em `systemd/`, `exec` do autostart comentado; reinício automático testado com `kill -9`) habilitados e rodando. Backups `*.bak-hsapporo-fase6`. O shell é dono de org.freedesktop.Notifications e o agente polkit registrado.
- Atalhos não podem ser testados com `wtype` (o Hyprland ignora binds do teclado virtual) — conferir com `hyprctl binds -j`; o teste real é do usuário.
- Lock ligado ao SUPER+ESCAPE **sem teste com a senha real** (o usuário dispensou). Se travar: TTY → `hyprctl --instance 0 eval 'hl.config({ misc = { allow_session_lock_restore = true } })'` e `systemctl --user restart hokkaido_sapporo-shell`.
- Pendências: testar o ditado quando houver microfone; opcionais — remover pacotes swaync/hyprpaper/polkit-kde-agent, tirar cores fixas do general/decoration (o `conf.theme` já sobrepõe).
- **13/11/2026: instalação deixou de ser por links** (pedido do usuário): `tools/install.sh` copia; links antigos trocados por arquivos; serviços `reenable` apontando para `~/.config/systemd/user/`; applier do fcitx5 copia os ícones.
- **Seletor de atalhos (13/11/2026)**: `hsapporo keybinds menu|list` (`lib/keybinds/keybinds.py`, walker dmenu), atalho `SUPER+?` (`SUPER + SHIFT + slash`). `~/.config/hypr/conf/keybinds.lua` (require **antes** de `conf.binds`, aprovado; backup `hyprland.lua.bak-hsapporo-keybinds`) embrulha `hl.bind` e as fábricas de `hl.dsp` para guardar tecla, ação e descrição (`{ description = … }` ou o comentário `-- …` no fim da linha); executa com `hyprctl eval 'hsapporo_run_bind(N)'`, lista com `hsapporo_dump_binds(arquivo)`. Binds do shell/clipboard têm descrição em pt-BR.
- **Temas a partir do Neovim (13/11/2026)**: `hsapporo theme from-nvim [--list|--dry-run|--force|--only a,b]` (`lib/theme/from_nvim.py`): nvim headless carrega cada colorscheme do Themify (sem os before/after; variantes claras com `background=light`) e lê Normal/Visual/Comment/LineNr/CursorLine/NormalFloat, grupos de sintaxe/diagnóstico e `terminal_color_0..15` → `~/.config/hokkaido_sapporo/themes/<nome>/colors.toml` com `nvim = "<colorscheme>"`. 118 gerados, 19 pulados (sem fundo opaco, cores iguais a outro, nome repetido, variante clara que depende de setup). Nome igual a embutido ganha `-nvim`. Só sobrescreve os que têm o cabeçalho `from-nvim`. Delegação no nvim testada: mesmos grupos que escolher o colorscheme direto no Themify.
- Nunca fazer commit: o usuário commita.

## Testar

```sh
bin/hsapporo clipboard list            # CLI
qs -c hokkaido_sapporo                 # shell em primeiro plano (pare o serviço antes)
tools/collect.sh [--dry-run]           # sistema → repo (depois de editar em ~/.config / ~/.local/share)
tools/install.sh [--dry-run|--force]   # repo → sistema (Arch zerado)
hsapporo shell shell ping              # IPC pelo socket (shell plugins | targets | paths)
hsapporo shell gallery toggle          # vitrine dos componentes (ligar em [plugins] enabled no shell.toml)
hsapporo shell start|stop|log          # serviço systemd de usuário
```
```sh
bin/hsapporo theme set <tema> --dry-run   # renderiza em ~/.cache/hokkaido_sapporo/next/files/
HOME=<tmp> HSAPPORO_NO_APPLY=1 bin/hsapporo theme set <tema>   # testar escrita sem tocar no HOME real
tools/check-names.sh                   # nome do upstream em algum arquivo?
tools/rebrand.sh <arquivo-do-upstream> # ponto de partida para portar um arquivo (relatório no stderr)
tools/upstream-diff.sh [--fetch] [--files] [antigo] [novo]
```
O nome do upstream só aparece montado em partes em `tools/lib/upstream.sh` — nunca escrevê-lo literalmente.
Testes em diretórios de estado temporários (`XDG_STATE_HOME=...`), nunca sobre o estado real sem avisar.

## Ao terminar uma fase

Atualizar este arquivo (decisões/estado) e, em `~/gh/kanto_kiryu/skills/`, a skill `arch` (mapa de modificações e como reverter) e, se mexeu em tema/template, a skill `hsapporo-theme`. Depois `npm run install:skill` no kanto_kiryu.
