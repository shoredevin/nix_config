{ config, pkgs, inputs, lib, ... }:

let
  cfg = config.modules.dev;

  legacy-pkgs = import inputs.nix-legacy {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
in {
  options.modules.dev = {
    enable = lib.mkEnableOption "Dev utils";

    users = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Users who get dev utils";
    };
  };

  config = lib.mkIf cfg.enable {

	sops.secrets."opencode-desktop" = {
      sopsFile = ../../../secrets/workstation.yaml;
      owner = "dshore";
    };

    users.users = lib.genAttrs ([ "dshore" ] ++ cfg.users) (user: {
      packages = with pkgs; [
        postgresql
        dbeaver-bin
        nodejs
        docker-compose
        postman
        androidStudioPackages.stable
        sops
        age
        neovim
        ripgrep
        fd
        gcc
        unzip
        gnumake
        tree-sitter
		lmstudio
    	opencode
		nicotine-plus
		moonlight-qt
		(pkgs.writeShellScriptBin "bootstrap-host" (builtins.readFile ../../../bin/new_bootstrap_host.sh))
		(pkgs.writeShellScriptBin "config" (builtins.readFile ../../../bin/config.sh))
		(pkgs.writeShellScriptBin "update-flake" (builtins.readFile ../../../bin/update-flake.sh))
      ];
      
      extraGroups = [ "docker" ];
    });

    environment.sessionVariables = {
      SOPS_AGE_KEY_FILE = "$HOME/.config/sops/age/keys.txt";
    };

    virtualisation.docker = {
      enable = true;

      autoPrune = {
        enable = true;
        dates = "weekly";
        flags = [ "--all" "--volumes" ];
      };

      daemon.settings = {
        "builder" = {
          "gc" = {
            "enabled" = true;
            "defaultKeepStorage" = "20GB";
          };
        };
      };
    };

virtualisation.docker.enableOnBoot = false;
    
    # services.postgresql = {
    #   enable = true;
    #   ensureDatabases = [ "mydatabase" ];    
    #   authentication = pkgs.lib.mkOverride 10 ''
    #     #type    database    DBuser    origin-address	  auth-method
    #     local    all         all       			  		      trust
    #     host     all         all       127.0.0.1/32     trust
    #     host     all         all       ::1/128          trust
    #   '';
    # };

    networking.firewall.allowedTCPPorts = [ 
      3000 
	  2234
    ];
    
	networking.firewall.allowedUDPPorts = [
	  2234
	];

    networking.extraHosts = ''
      127.0.0.1 tv.testinglocal.com
    '';
    
  };
}
