{ config, pkgs, lib, ... }:

let

  launchWebapp = pkgs.callPackage ../../pkgs/launch-webapp/default.nix { };
  makeWebapp = pkgs.callPackage ../../pkgs/make-webapp/default.nix { };

in {

  imports = [
	../apps/office-productivity/default.nix
  ];

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # COSMIC Desktop
  services.displayManager.cosmic-greeter.enable = true;
  services.desktopManager.cosmic.enable = true;

  # Audio & Printing
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.flatpak.enable = true;


  environment.systemPackages = with pkgs; [
	launchWebapp
	makeWebapp
  ];

}
