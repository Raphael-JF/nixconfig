{ config, lib, ... }:

let
  icloudChecks = lib.filterAttrs
    (name: _: lib.hasPrefix "icloud-backup-" name)
    config.globals.generated.checked-raph-services;
in
{
  services.homepage-dashboard.services = 
    {
      "Sauvegardes régulières" = 
        (lib.mapAttrsToList (name: _: {
          ${lib.removePrefix "icloud-backup-" name} = {
            icon = "mdi-camera";
            href = "https://${config.globals.raph-services.healthchecks.domain}";
            widget = {
              type = "healthchecks";
              url = "https://${config.globals.raph-services.healthchecks.domain}";
              key = "{{HOMEPAGE_VAR_HEALTHCHECKS_API_KEY}}";
              uuid = "{{HOMEPAGE_VAR_HEALTHCHECKS_${lib.replaceStrings [ "-" ] [ "_" ] name}}}";
            };
          };
        }) icloudChecks) ++
      [
        {
          "Desktop RAID" = {
            icon = "mdi-backup-restore";
            widget = {
              type = "healthchecks";
              url = "http://127.0.0.1:${toString config.globals.ports.healthchecks}";
              key = "{{HOMEPAGE_VAR_HEALTHCHECKS_API_KEY}}";
              uuid = "{{HOMEPAGE_VAR_HEALTHCHECKS_server_btrbk}}";   
            };
          };
        }
      ];
    };
}
