{ config, pkgs, lib, ... }:

{

  sops.secrets."miya-password" = {
    sopsFile = ../../secrets/family.yaml;
    neededForUsers = true; # Critical: makes the secret available during user creation on boot
  };

  users.users.miya = {
    isNormalUser = true;
    description = "Miya Shore";
    extraGroups = [ "networkmanager" ];
	hashedPasswordFile = config.sops.secrets."miya-password".path;
    packages = with pkgs; [

    ];
  };
}
