{ config, pkgs, inputs, ... }:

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
	  "d /home/arm/config 2775 1000 arm - -"
	  "d /home/arm/logs 2775 1000 media - -"
	  "d /home/arm/media 2775 1000 media - -"
	  "d /home/arm/Music 2775 1000 media - -"
	  "d /media/completed 2775 dshore arm - -"
	];

  # Services & Firewall
  services.jellyfin.enable = true;
  networking.firewall.allowedTCPPorts = [ 80 443 6081 8080 8096 8123 8482 8920 47990 ];

  # Intel VAAPI support for Sunshine's hardware encoder.
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };

  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

  # Sunshine is a systemd user service, so by default it can start under any
  # user with a graphical session. Restrict it to dshore so it does not also
  # try to run under arm and fight over the same Sunshine ports.
  systemd.user.services.sunshine.unitConfig.ConditionUser = "dshore";

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
    settings = {
      # The xdg-desktop-portal ScreenCast path does not work reliably with
      # this COSMIC session, so capture the DRM/KMS output directly.
      capture = "kms";

      # Allow the web UI to be reached by LAN address/name. Without these,
      # pairing fails with "CSRF Protection Error".
      csrf_allowed_origins = "https://192.168.50.214:47990,https://jellyfin:47990,https://jellyfin.local:47990";
    };
  };

  environment.systemPackages = with pkgs; [
    hello
    cowsay
    # System-wide COSMIC power defaults for all users: never suspend on AC or
    # battery. cosmic-config falls back to these files from XDG_DATA_DIRS when
    # a user has no local override.
    (runCommand "cosmic-power-defaults" { } ''
      mkdir -p "$out/share/cosmic/com.system76.CosmicIdle/v1"
      printf 'None' > "$out/share/cosmic/com.system76.CosmicIdle/v1/suspend_on_ac_time"
      printf 'None' > "$out/share/cosmic/com.system76.CosmicIdle/v1/suspend_on_battery_time"
    '')
  ];

  # Docker & Declarative ARM Container
  virtualisation.docker.enable = true;

  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.arm-rippers = {
    image = "docker.io/automaticrippingmachine/automatic-ripping-machine:2.25.0@sha256:802f6edfc7efd320bed832d1add9364f50d883587c890b546cd27fcc59441cf0";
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
      image = "ghcr.io/fletchto99/nicotine-plus-docker:3.3.11@sha256:3b2ef3ac02c183fb22311b618c1cf936bda11341beb7c0999b8493774f6de371";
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

  sops.secrets.hamh-token = {
	sopsFile = ../../secrets/secrets.yaml;
	mode = "0400";
  };

  security.acme = {
    acceptTerms = true;
    certs."theshore.family" = {
      domain = "jellyfin.theshore.family";
      extraDomainNames = [ "ripper.theshore.family" "matter.theshore.family" "ha.theshore.family" ];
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

      "matter.theshore.family" = {
        forceSSL = true;
        useACMEHost = "theshore.family";
        locations."/" = {
          proxyPass = "http://127.0.0.1:8482";
          proxyWebsockets = true; # Required for Jellyfin real-time sync / websockets
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
          '';
        };
      };

      "ha.theshore.family" = {
        forceSSL = true;
        useACMEHost = "theshore.family";
        locations."/" = {
          proxyPass = "http://127.0.0.1:8123";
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

services.home-assistant = {
  enable = true;
  extraComponents = [
    "default_config"
    "met"
    "radio_browser"
    "zha"
    "isal"
    "bluetooth"
    "bluetooth_adapters"
    "govee_ble"
	"ntfy"
  ];
  extraPackages = ps: with ps; [
    bleak-retry-connector
    govee-ble
    aiontfy
  ];
  config = {
    default_config = {};
	automation = "!include automations.yaml";
  };
};

  services.home-assistant-matter-hub = {
    enable = true;
    openFirewall = true; # opens TCP/UDP 5540 for Matter commissioning
    accessTokenFile = "/run/secrets/hamh-token"; # adjust to your secret path
    settings = {
      homeAssistantUrl = "http://127.0.0.1:8123";
      # Allow the public hostname when accessed through the nginx reverse proxy.
      httpAllowedHosts = [ "matter.theshore.family" ];
      # Optional: filter so only lights/switches are sent to Google Home
      # includeLabels = [ "google-home" ];
    };
  };

  # Avahi helps Matter mDNS discovery between your server and Google Home Minis
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };


}
