{ config, pkgs, lib, ... }:

{	
  sops.secrets."dshore-password" = {
    neededForUsers = true; # Critical: makes the secret available during user creation on boot
  };

  users.users.dshore = {
    isNormalUser = true;
    hashedPasswordFile = config.sops.secrets."dshore-password".path;
    description = "Devin Shore";
    extraGroups = [ 
      "networkmanager" 
      "wheel" 
      "docker" 
    ];
	openssh.authorizedKeys.keys = config.myConfig.ssh.adminKeys;
  };

  home-manager.users.dshore = import ./home.nix;
}
