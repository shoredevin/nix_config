{ pkgs }:

pkgs.writeShellScriptBin "bootstrap-host" (builtins.readFile ../../bin/new_bootstrap_host.sh)
