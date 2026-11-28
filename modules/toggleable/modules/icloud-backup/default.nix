{ lib, ... }:
{
  imports = [
    ./backup.nix
    ./auth.nix
    ./users.nix
  ];

  options.services.icloud-backup = {
    instances = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          savePath = lib.mkOption {
            type = lib.types.path;
            description = "Path to save the iCloud backup";
          };

          appleID = lib.mkOption {
            type = lib.types.str;
            description = "Apple ID";
          };
        };
      });

      default = {};
    };
  };
}
