{ pkgs }:

pkgs.writeShellScriptBin "update-flake" (builtins.readFile ../../bin/update-flake.sh)
