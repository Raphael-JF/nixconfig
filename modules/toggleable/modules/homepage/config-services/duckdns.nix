{ config, lib, ... }:

{
  services.homepage-dashboard.services = lib.optional
    (config.globals.generated.checked-raph-services ? duckdns)
    {
      "Nom de domaine" = [
        {
          duckdns = {
            icon = "mdi-domain";
            widget = {
              type = "healthchecks";
              url = "http://127.0.0.1:${toString config.globals.ports.healthchecks}";
              key = "{{HOMEPAGE_VAR_HEALTHCHECKS_API_KEY}}";
              uuid = "{{HOMEPAGE_VAR_HEALTHCHECKS_duckdns}}";   
            };
          };
        }
      ];
    };
}
