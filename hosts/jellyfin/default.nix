{ config, pkgs, inputs, ... }:

let
  pkgs-legacy = import inputs.nixpkgs-legacy {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
in
{
  imports = [
    ./hardware-configuration.nix
	../../modules/apps/disko/default-efi.nix
    ../../modules/core/desktop.nix
    ../../modules/core/auto-update.nix
  ];

  boot.kernelModules = [ "sg" ];

  modules.auto-update = {
    enable = true;
    operation = "switch";
  };

# Enforce exact numeric UID/GID matching ARM container expectations
  users.groups.arm = {
    gid = 1000;
  };

  users.users.arm = {
    isNormalUser = true; # Ensures NixOS respects explicit UID 1000
    uid = 1000;
    group = "arm";
    extraGroups = [ "cdrom" "docker" "media" ];
    home = "/home/arm";
    createHome = true;
  };

  users.groups.media = {};
  users.users.dshore.extraGroups = [ "media" ];
  users.users.jellyfin.extraGroups = [ "media" ];
  # users.users.arm.extraGroups = [ "media" ];

  # Enforce numeric 1000:1000 explicitly in tmpfiles rules
	systemd.tmpfiles.rules = [
	  "d /home/arm 2775 1000 media - -"
	  "d /home/arm/config 2775 1000 media - -"
	  "d /home/arm/logs 2775 1000 media - -"
	  "d /home/arm/media 2775 1000 media - -"
	  "d /home/arm/Music 2775 1000 media - -"
	];

  # Services & Firewall
  services.jellyfin.enable = true;
  networking.firewall.allowedTCPPorts = [ 80 443 6081 8080 8096 8920 47990 ];

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
  };

  environment.systemPackages = with pkgs; [
    hello
    cowsay
  ];

  # Docker & Declarative ARM Container
  virtualisation.docker.enable = true;

  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.arm-rippers = {
    image = "automaticrippingmachine/automatic-ripping-machine:latest";
    autoStart = true;

    ports = [
      "8080:8080"
    ];

    environment = {
      ARM_UID = "1000";
      ARM_GID = "1000";
      WEB_SERVER_IP = "0.0.0.0";
      WEB_SERVER_PORT = "8080";
    };

    volumes = [
      "/home/arm:/home/arm"
      "/home/arm/logs:/home/arm/logs"
      "/home/arm/config:/etc/arm/config"
	  "/media/completed:/home/arm/media/completed"
    ];

    devices = [
      "/dev/sr0:/dev/sr0"
    ];

    extraOptions = [
      "--privileged"
	  "--device=/dev/sr0:/dev/sr0:rwm"
	  "--device=/dev/sg0:/dev/sg0:rwm"
	  "--device-cgroup-rule=c *:* rwm"
      "--device-cgroup-rule=b *:* rwm"
	  "--cap-add=SYS_RAWIO"
    ];
  };


virtualisation.oci-containers = {
  containers = {
    nicotine-plus = {
      image = "ghcr.io/fletchto99/nicotine-plus-docker:latest"; # Use the appropriate tag/image reference
      autoStart = true;
      ports = [
        "6080:6080" # Web UI (HTTP)
        "6081:6081" # Web UI (HTTPS)
        "2234:2234" # P2P port example (adjust if needed)
      ];
      environment = {
        PUID = "1001"; # Match your host user ID (run `id` in terminal)
        PGID = "100"; # Match your host group ID
        TZ = "UTC";    # Set your local timezone
      };
      volumes = [
        "/var/lib/nicotine/config:/config"
        "/var/lib/nicotine/data:/data"
      ];
      extraOptions = [
        "--shm-size=1gb" # Recommended for stability with browser/GUI streaming containers
      ];
    };
  };
};

  sops.secrets.linode_api_token = {
	sopsFile = ../../secrets/linode.yaml;
    mode = "0400";
  };

  security.acme = {
    acceptTerms = true;
    certs."theshore.family" = {
      domain = "jellyfin.theshore.family";
      extraDomainNames = [ "ripper.theshore.family" ];
      dnsProvider = "linode";
      dnsResolver = "1.1.1.1:53";
      credentialFiles."LINODE_TOKEN_FILE" = config.sops.secrets.linode_api_token.path;
      group = "nginx";
    };
	defaults.email = "shore.devin@gmail.com";
  };

  services.nginx = {
    enable = true;

    # Recommended default security and performance settings
    recommendedTlsSettings = true;
    recommendedOptimisation = true;
    recommendedGzipSettings = true;

    # Define your virtual hosts (reverse proxies)
    virtualHosts = {
      "jellyfin.theshore.family" = {
        forceSSL = true;
        useACMEHost = "theshore.family";
        locations."/" = {
          proxyPass = "http://127.0.0.1:8096";
          proxyWebsockets = true; # Required for Jellyfin real-time sync / websockets
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
          '';
        };
      };

      "ripper.theshore.family" = {
        forceSSL = true;
        useACMEHost = "theshore.family";
        locations."/" = {
          proxyPass = "http://127.0.0.1:8080";
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
          '';
        };
      };
    };
  };

}
