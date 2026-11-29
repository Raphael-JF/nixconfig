{lib, ...}:
{
  raph-services = lib.mkOption {
    default = {};

    type = lib.types.attrsOf (lib.types.submodule {
      options = {
        systemdUnit = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Associated systemd unit";
        };

        aliases = {
          enable = lib.mkEnableOption "Systemd shell aliases";
        };

        healthcheck = {
          enable = lib.mkEnableOption "Healthchecks monitoring";
        };

        auth = {
          enable = lib.mkEnableOption "Centralized authentication";

          domain = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
          };

          method = lib.mkOption {
            type = lib.types.enum [ "proxy" "oidc" ];
            default = "proxy";
          };

          allowedGroups = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ "admins" ];
          };
        };

        # homeboard = {
        #   enable = lib.mkEnableOption "Homeboard integration";
        # };
      };
    });
  };
}
