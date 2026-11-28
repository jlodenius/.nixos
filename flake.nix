{
  description = "NixOS configuration - dendritic pattern with flake-parts";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    wrapper-modules.url = "github:BirdeeHub/nix-wrapper-modules";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:Mic92/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stockfin = {
      url = "github:jlodenius/stockfin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mlqs = {
      url = "github:daphen/mlqs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    paj = {
      url = "github:jlodenius/paj/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    paj-rc = {
      url = "github:jlodenius/paj-rc/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    paj-captain.url = "github:jlodenius/paj-captain/master";
    paj-voice.url = "github:jlodenius/paj-voice/master";

    claude-agent-sdk = {
      url = "github:pi-pod/pi-claude-agent-sdk/main";
      flake = false;
    };

    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };

    tmux-link-picker = {
      url = "github:jlodenius/tmux-link-picker/master";
      flake = false;
    };

    # Neovim plugin sources
    paj-nvim = {
      url = "github:jlodenius/paj.nvim/master";
      flake = false;
    };

    vgit-nvim = {
      url = "github:tanvirtin/vgit.nvim";
      flake = false;
    };

    vim-maximizer = {
      url = "github:szw/vim-maximizer";
      flake = false;
    };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;} {
      imports =
        (inputs.import-tree ./modules).imports
        ++ (inputs.import-tree ./packages).imports
        ++ [
          ./flake-parts.nix
          ./hosts/thinkpad
          ./hosts/framework
        ];
    };
}
