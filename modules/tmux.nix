{inputs, ...}: {
  flake.nixosModules.tmux = {config, ...}: let
    c = config.colours;
  in {
    home-manager.users.jacob = {pkgs, ...}: let
      openTarget = pkgs.writeShellApplication {
        name = "tmux-helium-open";
        runtimeInputs = [pkgs.jq pkgs.niri];
        text = ''
          helium-open "$1"
          # Opening from a popup may not focus Helium on Wayland.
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
          {
            plugin = pkgs.callPackage "${inputs.tmux-link-picker}/package.nix" {};
            extraConfig = ''
              set -g @link-picker-opener "${openTarget}/bin/tmux-helium-open"
              set -g @link-picker-color 'fg:${c.foreground},bg:${c.background},fg+:${c.cyan},bg+:${c.selection},prompt:${c.cyan},pointer:${c.yellow},hl:${c.yellow},hl+:${c.yellow}'
            '';
          }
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
