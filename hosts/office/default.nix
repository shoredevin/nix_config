{ config, pkgs, lib, ... }:

let
  dood = pkgs.callPackage ../../pkgs/dood/default.nix { };
in { 
  imports = [
    ./hardware-configuration.nix
    ../../modules/core/desktop.nix
    ../../modules/apps/dev/default.nix
	../../modules/apps/gaming/default.nix
    ../../modules/apps/sops-workstation/default.nix
	../../modules/apps/vm/default.nix
	../../users/senna/default.nix
  ];

  modules.dev.enable = true;

#  modules.firefox.catppuccin = {
#	flavor = "mocha";
#	accent = "mauve";
#  };

  systemd.services.systemd-suspend.environment.SYSTEMD_SLEEP_FREEZE_USER_SESSIONS = "false";
  
  hardware.graphics = { 
	  enable = true; 
  };

  services.xserver.videoDrivers = ["nvidia"];

  # hardware.nvidia only adds these to boot.kernelModules when
  # services.xserver.enable is true. This host runs Wayland/COSMIC without
  # X11, so load them explicitly before greetd starts. Otherwise cosmic-comp
  # can start before nvidia-drm is ready and the greeter exits with
  # "Backend initialized without output".
  boot.kernelModules = [ "nvidia" "nvidia_modeset" "nvidia_drm" ];
  
  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = false;
    open = false;
    nvidiaSettings = true;
    # package = config.boot.kernelPackages.nvidiaPackages.legacy_535;
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
  };

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    XDG_SESSION_TYPE = "wayland";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
  };

  environment.systemPackages = with pkgs; [
    btop
	tailscale
	dood  
  ];

}
	   
