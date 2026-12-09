{ config, pkgs, lib, ... }:

{ 
  imports = [
	./hardware-configuration.nix
	../../modules/core/desktop.nix
	../../modules/apps/dev/default.nix
	../../modules/apps/sops-workstation/default.nix
	../../modules/apps/vm/default.nix
  ];

  modules.dev.enable = true;

  modules.firefox.catppuccin = {
   flavor = "mocha";
   accent = "mauve";
  };

  boot.blacklistedKernelModules = [ "raydium_i2c_ts" ];

  services.power-profiles-daemon.enable = false;
  services.tlp = {
	enable = true;

	settings = {
	  START_CHARGE_THRESH_BAT0 = 75;
	  STOP_CHARGE_THRESH_BAT0 = 80;
	};
  };
  
  environment.sessionVariables = {
    COSMIC_DISABLE_HARDWARE_CURSORS = "1";
    COSMIC_DISABLE_DIRECT_SCANOUT = "1";
  };

  boot.kernelParams = [
    "iommu=pt"
    "amdgpu.backlight=0"
    "amdgpu.dcdebugmask=0x10"
    "amdgpu.psr=0"
  ];

}
	   
