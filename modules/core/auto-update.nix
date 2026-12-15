{ config, pkgs, lib, ... }:

let
	cfg = config.modules.auto-update;
	
	message = if cfg.operation == "boot" then
    	"A new configuration has been prepared for ${config.networking.hostName}. It will apply on the next reboot."
  	else
    	"System configuration successfully updated and switched on ${config.networking.hostName}.";
in {
  options.modules.auto-update = {
	enable = lib.mkEnableOption "auto-update module";
	
    operation = lib.mkOption {
      type = lib.types.enum [ "boot" "switch" "test" "dry-run" ];
      default = "boot";
      description = "Operation to perform during system auto-upgrade (e.g., boot or switch).";
    };
  };

  config = lib.mkIf cfg.enable {
	sops.secrets.ntfy_env = {
	  sopsFile = ../../secrets/auto-update.yaml;
 	  mode = "0400";
	  owner = "root";
	};

	system.autoUpgrade = {
	  enable = true;
	  dates = "00:00";
	  persistent = true; # Runs missed updates immediately on boot if offline at 00:00
	  randomizedDelaySec = "30min";
	  flake = "github:shoredevin/nix_config/main";
	  operation = cfg.operation;
	};

	systemd.services.nixos-upgrade = {
	  onFailure = [ "notify-ntfy-failure.service" ]; 

	  serviceConfig = {
	    # Load credentials into service
	    EnvironmentFile = config.sops.secrets.ntfy_env.path;

	    # NetworkManager-wait-online is disabled globally to speed up boot, so
	    # network-online.target is reached before Wi-Fi/DNS is actually usable.
	    # Wait for GitHub to be reachable; otherwise Nix silently falls back to a
	    # cached (possibly stale) flake and can roll the system back to an old
	    # generation.
	    ExecStartPre = pkgs.writeShellScript "wait-for-network" ''
	      i=0
	      while [ "$i" -lt 60 ]; do
	        if ${pkgs.curl}/bin/curl -fsS --max-time 5 \
	          https://api.github.com/repos/shoredevin/nix_config/commits/main >/dev/null; then
	          exit 0
	        fi
	        i=$((i + 1))
	        ${pkgs.coreutils}/bin/sleep 5
	      done
	      echo "Network/GitHub unavailable; refusing to upgrade from cached flake." >&2
	      exit 1
	    '';
	 
	  ExecStartPost = pkgs.writeShellScript "ntfy-success-hook" ''
	    ${pkgs.curl}/bin/curl -s \
	      -H "''$NTFY_AUTH_HEADER" \
	      -H "Title: NixOS Update Ready" \
	      -H "Priority: default" \
	      -d "${message}" \
	      https://ntfy.poketools.info/nix-update
	  '';
	};
	};

	systemd.services.notify-ntfy-failure = {
	description = "Alert admin of failed NixOS upgrade via authenticated ntfy";

	serviceConfig = {
	  Type = "oneshot";
	  EnvironmentFile = config.sops.secrets.ntfy_env.path;
	};

	script = ''
	  ${pkgs.curl}/bin/curl -s \
	    -H "''$NTFY_AUTH_HEADER" \
	    -H "Title: NixOS Upgrade FAILED" \
	    -H "Priority: high" \
	    -d "Background upgrade failed on ${config.networking.hostName}. Check 'journalctl -u nixos-upgrade'." \
	    https://ntfy.poketools.info/nix-update
	'';
	};
  };
}
