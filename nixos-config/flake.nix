{
  description = "i've spent way too much time on nix";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    # Matches nixpkgs-stable; used by the stable family hosts (pc, leptup).
    home-manager-stable.url = "github:nix-community/home-manager/release-26.05";
    home-manager-stable.inputs.nixpkgs.follows = "nixpkgs-stable";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    # https://github.com/thiagokokada/nix-alien
    # nix-alien.url = "github:thiagokokada/nix-alien";

    stylix.url = "github:danth/stylix";
    stylix.inputs.nixpkgs.follows = "nixpkgs";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/0.1";

    zen-browser.url = "github:0xc000022070/zen-browser-flake";
    zen-browser.inputs.nixpkgs.follows = "nixpkgs";

    # For apps that must stay newer than stable. RustDesk 1.4.5 in 26.05 has
    # published critical holes. Update with `nix flake update nixpkgs-fresh`.
    nixpkgs-fresh.url = "github:nixos/nixpkgs/nixos-unstable";

    # Not in nixpkgs. Repackages Helium's own release tarball.
    helium.url = "github:amaanq/helium-flake";
    helium.inputs.nixpkgs.follows = "nixpkgs-stable";

    nix-flatpak.url = "github:gmodena/nix-flatpak";

    auto-cpufreq.url = "github:AdnanHodzic/auto-cpufreq";
    auto-cpufreq.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    claude-code.url = "github:sadjow/claude-code-nix";
    claude-code.inputs.nixpkgs.follows = "nixpkgs";

    codex-cli.url = "github:sadjow/codex-cli-nix";
    codex-cli.inputs.nixpkgs.follows = "nixpkgs";

    serena.url = "github:oraios/serena";
    serena.inputs.nixpkgs.follows = "nixpkgs";

    # flake-compat = {
    #   type = "github";
    #   owner = "edolstra";
    #   repo = "flake-compat";
    #   flake = false;
    # };
    # prismlauncher = {
    #   url = "github:Diegiwg/PrismLauncher-Cracked";
    #   inputs = {
    #     flake-compat.follows = "flake-compat";
    #     nixpkgs.follows = "nixpkgs";
    #   };
    # };
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    nixpkgs-stable,
    home-manager,
    disko,
    stylix,
    determinate,
    sops-nix,
    # auto-cpufreq,
    ...
  }: let
    inherit (self) outputs;
    system = "x86_64-linux";

    # Helper to create configured pkgs-stable lazily
    # Only evaluates when pkgs-stable is actually accessed in modules
    mkPkgsStable = system:
      import nixpkgs-stable {
        inherit system;
        config = {
          allowUnfree = true;
          allowUnfreePredicate = _: true;
        };
      };

    # Family machines (Dad's PC and laptop): stable nixpkgs, Dad's own
    # home-manager config, none of the dev tooling. `username` is Dad's account.
    mkFamilyHost = hostname: username: hostModule:
      nixpkgs-stable.lib.nixosSystem {
        specialArgs = {
          inherit hostname inputs outputs system username;
        };
        modules = [
          hostModule
          {nixpkgs.hostPlatform = system;}
        ];
      };
  in {
    nixosConfigurations = {
      pc = mkFamilyHost "pc" "lux" ./hosts/pc.nix;
      leptup = mkFamilyHost "leptup" "dad" ./hosts/leptup.nix;

      # Lux's former dev setup for the ASUS laptop (now Dad's `leptup`).
      # Kept building so it does not rot; not deployed anywhere.
      leptup-lux = nixpkgs.lib.nixosSystem {
        specialArgs = {
          hostname = "leptup";
          username = "lux";
          inherit inputs outputs system;
          pkgs-stable = mkPkgsStable system;
        };
        modules = [
          ./hosts/leptup-lux.nix # > Our main nixos configuration file
          disko.nixosModules.disko
          ./hosts/disk.nix # disko config file
          {
            _module.args.disks = ["/dev/nvme0n1"];
            nixpkgs.hostPlatform = system;
          }
          stylix.nixosModules.stylix
          determinate.nixosModules.default
          sops-nix.nixosModules.sops
          # auto-cpufreq.nixosModules.default
        ];
      };
    };

    # Standalone home-manager configuration entrypoint
    homeConfigurations = {
      "lux@leptup" = home-manager.lib.homeManagerConfiguration {
        # Use lazy evaluation - only instantiated when building this config
        pkgs = nixpkgs.legacyPackages.${system};
        extraSpecialArgs = {
          inherit inputs outputs system;
          pkgs-stable = mkPkgsStable system;
        };
        modules = [
          # Set allowUnfree for home-manager
          {
            nixpkgs.config.allowUnfree = true;
            nixpkgs.config.allowUnfreePredicate = _: true;
          }
          ./hosts/home.nix
          stylix.homeManagerModules.stylix
        ];
      };
    };

    nixosModules = {
      nvidia = import ./modules/easyNvidia;
    };
  };
}
