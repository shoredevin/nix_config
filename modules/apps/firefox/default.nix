{ config, pkgs, lib, ... }:

{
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

      # Catppuccin Mocha - Blue theme. Installing a theme this way also
      # makes it the active theme.
      "{2adf0361-e6d8-4b74-b3bc-3f450e8ebb69}" = {
        installation_mode = "force_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/catppuccin-mocha-blue-git/latest.xpi";
      };
    };
  };
}
