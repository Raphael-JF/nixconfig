{ config, lib,   ... }:

{
  services.homepage-dashboard.services = [
    {
      "Sauvegardes iCloud" = lib.map (name: {
        ${name} = {
          icon = "mdi-camera";
          widget = {
            type = "healthchecks";
            url = "http://127.0.0.1:${toString config.globals.ports.healthchecks}";
            key = "{{HOMEPAGE_VAR_HEALTHCHECKS_API_KEY}}";
            uuid = "{{HOMEPAGE_VAR_HEALTHCHECKS_${lib.replaceStrings [ "-" ] [ "_" ] name}}}";          };
        };
      }) (lib.filter (lib.hasPrefix "icloud-backup-")
  config.globals.generated.checked-raph-services);
    }
  ];
}
