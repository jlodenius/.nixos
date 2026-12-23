{inputs, ...}: {
  flake.nixosModules.desktop = {pkgs, ...}: {
    # Graphics
    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };

    # Bluetooth
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
      package = pkgs.bluez5-experimental;
      settings = {
        Policy = {
          AutoEnable = true;
        };
      };
    };

    # Audio
    security.rtkit.enable = true;
    services.pulseaudio.enable = false;

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;

      wireplumber = {
        enable = true;
        extraConfig = {
          "10-bluez" = {
            "monitor.bluez.properties" = {
              "bluez5.enable-sbc-xq" = true;
              "bluez5.enable-msbc" = true;
              "bluez5.enable-hw-volume" = true;
              "bluez5.codecs" = ["sbc" "sbc_xq" "aac" "ldac" "aptx" "aptx_hd" "cvsd" "msbc" "lc3"];
            };
          };
        };
      };
    };

    # Screen sharing (generic portal, compositor adds its own)
    xdg.portal = {
      enable = true;
      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
      ];
    };

    # Fonts
    fonts.packages = with pkgs; [
      nerd-fonts.geist-mono
    ];

    programs.dconf.enable = true;

    # Security for GUI session
    services.gnome.gnome-keyring.enable = true;
    security.polkit.enable = true;

    # Enable kernel keyring for login sessions (needed for bitwarden CLI session caching)
    security.pam.services.login.enableGnomeKeyring = true;
    security.pam.services.login.rules.session.keyinit = {
      order = 5000;
      control = "optional";
      modulePath = "pam_keyinit.so";
      args = ["force" "revoke"];
    };

    home-manager.users.jacob = {
      config,
      lib,
      pkgs,
      ...
    }: let
      heliumOpen = pkgs.writeShellApplication {
        name = "helium-open";
        runtimeInputs = [pkgs.jq pkgs.coreutils pkgs.niri];
        text = lib.removePrefix "#!/usr/bin/env bash\n" (builtins.readFile ./niri/scripts/helium-open.sh);
      };
      heliumMimeTypes = [
        "text/html"
        "application/pdf"
        "application/xhtml+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "x-scheme-handler/about"
        "x-scheme-handler/unknown"
      ];
    in {
      home.sessionVariables = {
        MOZ_ENABLE_WAYLAND = "1";
        XDG_CONFIG_HOME = "$HOME/.config";
        BROWSER = "helium-open";
      };

      xdg.desktopEntries.helium-open = {
        name = "Opener";
        exec = "${lib.getExe heliumOpen} %U";
        noDisplay = true;
        mimeType = heliumMimeTypes;
      };
      xdg.mimeApps = {
        enable = true;
        defaultApplications = lib.genAttrs heliumMimeTypes (_: "helium-open.desktop");
      };

      # GTK, QT & Dark theme
      gtk = {
        enable = true;
        iconTheme = {
          name = "Adwaita";
          package = pkgs.adwaita-icon-theme;
        };
        theme = {
          name = "Adwaita-dark";
          package = pkgs.gnome-themes-extra;
        };
        gtk3.extraConfig.gtk-application-prefer-dark-theme = 1;
        gtk4.extraConfig.gtk-application-prefer-dark-theme = 1;
        # 26.05 default: gtk4 apps no longer inherit gtk.theme (rely on prefer-dark)
        gtk4.theme = null;
      };

      qt = {
        enable = true;
        # GTK2 opens an X11 connection even in Wayland apps, making Xwayland failures fatal.
        platformTheme.name = "qtct";
        style.name = "adwaita-dark";
      };

      dconf.settings = {
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
        };
      };

      # Set up directories
      xdg.userDirs = {
        enable = true;
        createDirectories = true;
        # 26.05 default: don't export XDG_*_DIR as session variables
        setSessionVariables = false;

        download = "${config.home.homeDirectory}/Downloads";
        documents = "${config.home.homeDirectory}/Documents";
        pictures = "${config.home.homeDirectory}/Pictures";

        desktop = "${config.home.homeDirectory}";
        music = "${config.home.homeDirectory}";
        videos = "${config.home.homeDirectory}";
        templates = "${config.home.homeDirectory}";
        publicShare = "${config.home.homeDirectory}";
      };
      home.file."Pictures/screenshots/.keep".text = "";

      programs.vicinae = {
        enable = true;
        systemd.enable = true;
      };
      systemd.user.services.vicinae.Service.Environment = ["QT_QPA_PLATFORM=wayland"];

      # User packages
      home.packages = with pkgs; [
        heliumOpen
        # System & UI
        bluetuith
        grim
        slurp
        wf-recorder
        hyprpolkitagent

        # CLI utils
        fd
        jq
        wl-clipboard
        keyutils
        unzip

        # Applications
        inputs.stockfin.packages.${pkgs.stdenv.hostPlatform.system}.default
        discord
        slack
        (teams-for-linux.overrideAttrs (old: {
          # Disabling the Teams shim alone leaves Electron's broken native API visible.
          postPatch =
            (old.postPatch or "")
            + ''
              substituteInPlace app/browser/tools/documentPictureInPicture.js \
                --replace-fail 'module.exports = { init };' 'module.exports = {
                  init(_config, win = globalThis) {
                    delete win.documentPictureInPicture;
                    delete win.DocumentPictureInPicture;
                  }
                };'
            '';
        }))
        nordpass
        bitwarden-desktop
        bitwarden-cli
        spotify
        pavucontrol
        mpv
        networkmanagerapplet
        postman
      ];

      # rbw - fast Bitwarden CLI (uses background daemon for instant lookups)
      programs.rbw = {
        enable = true;
        settings = {
          base_url = "https://vault.bitwarden.eu";
          email = "jacob@lodenius.com";
          pinentry = pkgs.pinentry-qt;
        };
      };
    };
  };
}
