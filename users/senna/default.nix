{ config, pkgs, lib, ... }:

{

  sops.secrets."senna-password" = {
    sopsFile = ../../secrets/family.yaml;
    neededForUsers = true; # Critical: makes the secret available during user creation on boot
  };

  users.users.senna = {
    isNormalUser = true;
    description = "Senna Shore";
    extraGroups = [ "networkmanager" ];
	hashedPasswordFile = config.sops.secrets."senna-password".path;
    packages = with pkgs; [

    ];
  };
}
