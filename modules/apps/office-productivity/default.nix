{ config, pkgs, lib, ... }:

{

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  services.printing = {
    enable = true;
    drivers = with pkgs; [
      cups-filters
      cups-browsed
    ];
  };

  environment.systemPackages = with pkgs; [
    libreoffice
	simple-scan
  ];
}
