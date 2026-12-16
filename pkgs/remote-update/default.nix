{ pkgs }:

pkgs.writeShellScriptBin "remote-update" (builtins.readFile ../../bin/remote-update.sh)
