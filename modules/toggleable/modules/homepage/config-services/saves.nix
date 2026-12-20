{ config, lib, ... }:

let
  icloudChecks = lib.filterAttrs
    (name: _: lib.hasPrefix "icloud-backup-" name)
    config.globals.generated.checked-raph-services;
in
{
  services.homepage-dashboard.services = [
    {
      "Sauvegardes régulières" = 
        (lib.mapAttrsToList (name: _: {
          ${lib.removePrefix "icloud-backup-" name} = {
            icon = "mdi-camera";
            href = "https://${config.globals.raph-services.healthchecks.auth.domain}"; # access from the outside
            description = "Sauvegarde iCloud de ${name}";
            widget = {
              type = "healthchecks";
              url = "http://127.0.0.1:${toString config.globals.ports.healthchecks}"; # access from the inside
              key = "{{HOMEPAGE_VAR_HEALTHCHECKS_API_KEY}}";
              uuid = "{{HOMEPAGE_VAR_HEALTHCHECKS_${lib.replaceStrings [ "-" ] [ "_" ] name}}}";
            };
          };
        }) icloudChecks) ++
      [
        {
          "Desktop RAID" = {
            icon = "mdi-backup-restore";
            description = "Sauvegarde du RAID du bureau";
            href = "https://${config.globals.raph-services.healthchecks.auth.domain}"; # access from the outside
            widget = {
              type = "healthchecks";
              url = "http://127.0.0.1:${toString config.globals.ports.healthchecks}"; # access from the inside
              key = "{{HOMEPAGE_VAR_HEALTHCHECKS_API_KEY}}";
              uuid = "{{HOMEPAGE_VAR_HEALTHCHECKS_server_btrbk}}";   
            };
          };
        }
      ];
    }
  ];
}
