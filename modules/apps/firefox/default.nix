{ config, pkgs, lib, ... }:

let
  cfg = config.modules.firefox.catppuccin;

  # Catppuccin publishes signed static themes on AMO. These IDs let us select
  # a flavor/accent declaratively without needing the Firefox Color add-on.
  catppuccinThemes = {
    mocha = {
      blue = {
        id = "{2adf0361-e6d8-4b74-b3bc-3f450e8ebb69}";
        slug = "catppuccin-mocha-blue-git";
      };
      flamingo = {
        id = "{49783482-0579-4c89-9b46-674b2c8d3c53}";
        slug = "catppuccin-mocha-flamingo-git";
      };
      green = {
        id = "{f4363cd3-9ba9-453d-b2b2-66e6e1bafe73}";
        slug = "catppuccin-mocha-green-git";
      };
      lavender = {
        id = "{8446b178-c865-4f5c-8ccc-1d7887811ae3}";
        slug = "catppuccin-mocha-lavender-git";
      };
      mauve = {
        id = "{76aabc99-c1a8-4c1e-832b-d4f2941d5a7a}";
        slug = "catppuccin-mocha-mauve-git";
      };
      rosewater = {
        id = "{5b78178f-135d-4df2-821f-1f289be7f348}";
        slug = "catppuccin-mocha-rosewater-git";
      };
    };

    macchiato = {
      blue = {
        id = "{d49033ac-8969-488c-afb0-5cdb73957f41}";
        slug = "catppuccin-macchiato-blue";
      };
      flamingo = {
        id = "{03f8dbf5-5054-44b3-9443-4bb24d981e90}";
        slug = "catppuccin-macchiato-flamingo";
      };
      green = {
        id = "{5dff4698-8117-41cd-8377-de57f671d736}";
        slug = "catppuccin-macchiato-green";
      };
      lavender = {
        id = "{15cb5e64-94bd-41aa-91cf-751bb1a84972}";
        slug = "catppuccin-macchiato-lavender2";
      };
      rosewater = {
        id = "{a5726845-3a00-4076-8601-b9b943dfcddc}";
        slug = "catppuccin-macchiato-rosewater";
      };
    };

    frappe = {
      blue = {
        id = "{0f28d17a-46f0-4fe1-8696-1676de0a87f2}";
        slug = "catppuccin-frappe-blue";
      };
      flamingo = {
        id = "{cb69ead4-b74b-4efa-a49b-8d921eca8947}";
        slug = "catppuccin-frappe-flamingo";
      };
      green = {
        id = "{106ca6d4-1fbf-4665-b968-88a3ff31de3a}";
        slug = "catppuccin-frappe-green";
      };
      lavender = {
        id = "{5ee380f7-abda-467c-ae9a-d30bf8f0d1d6}";
        slug = "catppuccin-frappe-lavender";
      };
      rosewater = {
        id = "{d39d5a2f-2f99-4744-b904-793881cbc306}";
        slug = "catppuccin-frappe-rosewater2";
      };
    };

    latte = {
      blue = {
        id = "{68f3538d-3881-45f4-aa73-288b010b39a1}";
        slug = "catppuccin-latte-blue-git";
      };
      flamingo = {
        id = "{80a64fa5-f058-482c-a2fc-ec0c329a5910}";
        slug = "catppuccin-latte-flamingo-git";
      };
      green = {
        id = "{98439b1c-46b2-4e72-8b58-7b996112f199}";
        slug = "catppuccin-latte-green-git";
      };
      lavender = {
        id = "{bc6fdbef-4c18-4967-9899-7803fdcaf3b4}";
        slug = "catppuccin-latte-lavender-git";
      };
      mauve = {
        id = "{c827c446-3d00-4160-a992-3ebcbe6d81a6}";
        slug = "catppuccin-latte-mauve-git";
      };
      rosewater = {
        id = "{42698af3-f4a0-4864-8a72-236e99d30345}";
        slug = "catppuccin-latte-rosewater-git";
      };
    };
  };

  catppuccinTheme =
    catppuccinThemes.${cfg.flavor}.${cfg.accent}
      or (throw ''
        No official Catppuccin Firefox theme is published on AMO for
        ${cfg.flavor}/${cfg.accent}. Available accents for ${cfg.flavor}:
        ${lib.concatStringsSep ", " (builtins.attrNames catppuccinThemes.${cfg.flavor})}
      '');
in {
  options.modules.firefox.catppuccin = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install and activate a Catppuccin Firefox theme.";
    };

    flavor = lib.mkOption {
      type = lib.types.enum [ "latte" "frappe" "macchiato" "mocha" ];
      default = "mocha";
      description = "Catppuccin flavor to use.";
    };

    accent = lib.mkOption {
      type = lib.types.enum [
        "rosewater"
        "flamingo"
        "pink"
        "mauve"
        "red"
        "maroon"
        "peach"
        "yellow"
        "green"
        "teal"
        "sky"
        "sapphire"
        "blue"
        "lavender"
      ];
      default = "blue";
      description = "Catppuccin accent to use.";
    };
  };

  config = {
    programs.firefox = {
      enable = true;
      preferences = {
        "browser.newtabpage.activity-stream.showWeather" = true;
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.feeds.section.highlights" = false;
        "browser.newtabpage.activity-stream.system.showSponsored" = false;
      };

      policies.ExtensionSettings = {
        # Install uBlock Origin automatically and prevent it from being removed.
        "uBlock0@raymondhill.net" = {
          installation_mode = "force_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
        };
      } // lib.optionalAttrs cfg.enable {
        ${catppuccinTheme.id} = {
          installation_mode = "force_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/${catppuccinTheme.slug}/latest.xpi";
        };
      };

      # Force_installed themes are only switched on when Firefox first installs
      # them. If the theme is already present but another theme is active (for
      # example after changing the accent in this config), the policy does not
      # re-activate it, and extensions.activeThemeID is just a bookkeeping pref
      # rather than something Firefox reads to select a theme. Enabling the
      # add-on through AddonManager on each startup makes the config stick.
      autoConfig = lib.mkIf cfg.enable ''
        // Activate the Catppuccin theme configured by NixOS.
        (function () {
          const themeId = "${catppuccinTheme.id}";

          function activateTheme() {
            try {
              const { AddonManager } = ChromeUtils.importESModule(
                "resource://gre/modules/AddonManager.sys.mjs"
              );
              AddonManager.getAddonByID(themeId).then(addon => {
                if (addon && !addon.isActive) {
                  addon.enable();
                }
              });
            } catch (e) {
              // Never let theme selection break Firefox startup.
            }
          }

          Services.obs.addObserver(function onStartup() {
            Services.obs.removeObserver(onStartup, "browser-delayed-startup-finished");
            activateTheme();
          }, "browser-delayed-startup-finished");
        })();
      '';
    };
  };
}
