{...}: {
  flake.nixosModules.tmux = {
    config,
    pkgs,
    ...
  }: let
    c = config.colours;
  in {
    home-manager.users.jacob = {pkgs, ...}: let
      pickTarget = pkgs.writeShellApplication {
        name = "tmux-pick-target";
        runtimeInputs = [pkgs.coreutils pkgs.jq pkgs.niri pkgs.tmux pkgs.thumbs pkgs.wl-clipboard];
        text = ''
          selection=$(mktemp)
          trap 'rm -f -- "$selection"' EXIT
          tmux capture-pane -pJ | thumbs --unique --reverse --target "$selection" \
            --position off_right --contrast \
            --fg-color '${c.foreground}' --bg-color '${c.background}' \
            --select-fg-color '${c.cyan}' --select-bg-color '${c.selection}' \
            --hint-fg-color '${c.background}' --hint-bg-color '${c.yellow}' \
            --multi-fg-color '${c.background}' --multi-bg-color '${c.muted.yellow}'
          [[ -s "$selection" ]] || exit 0
          target=$(<"$selection")

          # Thumbs can include a Markdown link's closing delimiter and sentence period.
          if [[ "$target" == http://* || "$target" == https://* || "$target" == file:///* ]]; then
            url=$target
            if [[ "$url" == *').' ]]; then
              url=''${url%.}
            fi
            opens=''${url//[^\(]/}
            closes=''${url//[^\)]/}
            while [[ "$url" == *')' ]] && ((''${#closes} > ''${#opens})); do
              url=''${url%)}
              closes=''${closes%)}
              target=$url
            done
          fi

          if [[ "$1" == copy ]]; then
            # The clipboard owner outlives the popup; don't let it keep the PTY open.
            printf '%s' "$target" | wl-copy >/dev/null 2>&1
            exit 0
          fi

          case "$target" in
            http://*|https://*|file:///*) ;;
            *)
              case "$target" in
                \~/*) target="$HOME/''${target:2}" ;;
              esac
              if [[ ! -f "$target" ]]; then
                tmux display-message 'Not a web link or an existing file'
                exit 0
              fi
              target=$(realpath -ms -- "$target")
              ;;
          esac
          helium-open "$target"
          # A launch from a tmux popup may not activate Helium on Wayland.
          window=$(niri msg -j windows 2>/dev/null | jq -r \
            '[.[] | select(.app_id == "helium")] | min_by(.id) | .id // empty') || window=""
          if [[ -n "$window" ]]; then
            niri msg action focus-window --id "$window" 2>/dev/null || true
          fi
        '';
      };
    in {
      programs.tmux = {
        enable = true;
        keyMode = "vi";
        prefix = "C-a";
        baseIndex = 1;
        escapeTime = 0;
        mouse = true;
        terminal = "tmux-256color";
        plugins = with pkgs; [
          tmuxPlugins.vim-tmux-navigator
          (tmuxPlugins.mkTmuxPlugin {
            pluginName = "tmux-scrollback";
            rtpFilePath = "scrollback.tmux";
            version = "unstable";
            src = fetchFromGitHub {
              owner = "jlodenius";
              repo = "tmux-scrollback";
              rev = "master";
              sha256 = "sha256-h9shW78P7X21dU0uZWNtK4gQCxuOx1umXwcISe1M3Fk=";
            };
          })
        ];
        extraConfig = ''
          # sync = synchronized output, stops TUI flicker (Claude Code, nvim)
          set-option -sa terminal-features '*:RGB:sync'
          set-option -g focus-events on

          # Extended keys: lets modified Enter (e.g. pi's Shift/Alt+Enter) reach apps
          set-option -sa terminal-features '*:extkeys'
          set-option -g extended-keys on
          set-option -g extended-keys-format csi-u

          # Bind å to enter copy-mode
          unbind [
          bind-key å copy-mode

          # Vim-like copy mode bindings
          bind-key -T copy-mode-vi v send-keys -X begin-selection
          bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel

          bind-key f display-popup -E -B -w 100% -h 100% -d '#{pane_current_path}' ${pickTarget}/bin/tmux-pick-target open
          bind-key F display-popup -E -B -w 100% -h 100% -d '#{pane_current_path}' ${pickTarget}/bin/tmux-pick-target copy

          # Split windows & open in current path
          unbind %
          bind | split-window -h -c "#{pane_current_path}"
          unbind '"'
          bind - split-window -v -c "#{pane_current_path}"
          bind c new-window -c "#{pane_current_path}"

          # Vim-like pane switching
          bind -r k select-pane -U
          bind -r j select-pane -D
          bind -r h select-pane -L
          bind -r l select-pane -R

          # Vim-like pane resizing
          bind -r C-k resize-pane -U 5
          bind -r C-j resize-pane -D 5
          bind -r C-h resize-pane -L 5
          bind -r C-l resize-pane -R 5

          # Maximise pane
          bind -r m resize-pane -Z

          # Status line
          set-option -g status-position top
          set -g status-bg "${c.background}"
          set -g status-fg "${c.foreground}"
          set -g status-left ""
          set -g status-right " #h: #S "
          set -g status-justify left
          set-window-option -g window-status-separator ""
          set-window-option -g window-status-format "#[bg=${c.background},fg=${c.comment}] #I #W "
          set-window-option -g window-status-current-format "#[bg=${c.surface},fg=${c.foreground}] #I #W "

          # Pane borders
          set -g window-style "bg=default,fg=${c.comment}"
          set -g window-active-style "bg=default,fg=${c.foreground}"
          set -g pane-border-style "bg=default,fg=${c.surface}"
          set -g pane-active-border-style "bg=default,fg=${c.surface}"
        '';
      };
    };
  };
}
