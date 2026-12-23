{ lib, pkgs }:

pkgs.writeScriptBin "dood" ''
  #!${lib.getExe pkgs.nodejs}
  ${builtins.readFile ../../bin/dood.js}
''
