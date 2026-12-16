{ pkgs }:

pkgs.writeShellScriptBin "config" (builtins.readFile ../../bin/config.sh)
