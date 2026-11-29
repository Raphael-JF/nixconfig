{ config, lib, ... }:
let
  icloudChecks = lib.filterAttrs
    (name: _: lib.hasPrefix "icloud-backup-" name)
    config.globals.generated.checked-raph-services;
in

{
  services.homepage-dashboard.services = [
    {
      "Sauvegardes iCloud" = lib.mapAttrsToList (name: _: {
        ${name} = {
          icon = "mdi-camera";
          widget = {
            type = "healthchecks";
            url = "http://127.0.0.1:${toString config.globals.ports.healthchecks}";
            key = "{{HOMEPAGE_VAR_HEALTHCHECKS_API_KEY}}";
            uuid = "{{HOMEPAGE_VAR_HEALTHCHECKS_${lib.replaceStrings [ "-" ] [ "_" ] name}}}";
          };
        };
      }) icloudChecks;
    }
  ];
}
