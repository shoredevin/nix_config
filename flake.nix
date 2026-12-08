{
  description = "A very basic flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    nix-legacy.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager = { 
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
        url = "github:nix-community/disko";
        inputs.nixpkgs.follows = "nixpkgs";
      };
	cosmic-greeter-switch = {
    	url = "github:shoredevin/cosmic-greeter-switch";
  		inputs.nixpkgs.follows = "nixpkgs";
	};
  };

  outputs = { self, nixpkgs, nix-legacy, home-manager, sops-nix, disko, cosmic-greeter-switch } @inputs:
    let
      shared-modules = [
        ./modules/core/common.nix
        ./modules/core/boot.nix
		./modules/core/ssh-keys.nix
        ./modules/apps/firefox/default.nix
		./users/dshore/default.nix
        
		home-manager.nixosModules.home-manager {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
	  	  home-manager.backupFileExtension = "backup";
        }
	  
		sops-nix.nixosModules.sops
        disko.nixosModules.disko
		cosmic-greeter-switch.nixosModules.default
      ];
      
      mkHost = { hostName, diskDevice ? "/dev/sda", extraModules ? [ ] }: nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs diskDevice; };
        modules = shared-modules ++ [
          ./hosts/${hostName}/default.nix
          { networking.hostName = hostName; }
		  { nixpkgs.hostPlatform = "x86_64-linux"; }
        ] ++ extraModules;
      };
    in {
      nixosConfigurations = {
        office           = mkHost { hostName = "office"; };
        thinkpad         = mkHost { hostName = "thinkpad"; };
        thunkpad         = mkHost { hostName = "thunkpad"; };
        livingroom       = mkHost { hostName = "livingroom"; };
        jellyfin         = mkHost { hostName = "jellyfin"; diskDevice = "/dev/nvme0n1";  };
        vm               = mkHost { hostName = "vm"; diskDevice = "/dev/vda"; };
      };  
    };  
}
