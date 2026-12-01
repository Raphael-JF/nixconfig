{lib, ...}:
{
  options.globals.raph-services = lib.mkOption {
    default = {};

    type = lib.types.attrsOf (lib.types.submodule {
      options = {

        aliases = {
          enable = lib.mkEnableOption "Systemd shell aliases";

          enableHealthcheck= lib.mkEnableOption "Healthchecks monitoring";

          systemdUnit = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Associated systemd unit";
          };
        };

        auth = {
          enable = lib.mkEnableOption "Centralized authentication";

          domain = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
          };

          allowedGroups = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ "admins" ];
          };
          upstream = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
          };

          authMode = lib.mkOption {
            type = lib.types.enum [
              "required"
              "optional"
            ];
            default = "required";
          };
        };

        # homeboard = {
        #   enable = lib.mkEnableOption "Homeboard integration";
        # };
      };
    });
  };
}
