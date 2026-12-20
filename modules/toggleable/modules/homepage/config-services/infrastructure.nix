
{ config, lib, ... }:

{
  services.homepage-dashboard.services = [
    {
      "Infrastructure" = [
        {
          "Duckdns" = {
            icon = "mdi-domain";
            description = "Service de DNS dynamique";
            widget = {
              type = "healthchecks";
              url = "http://127.0.0.1:${toString config.globals.ports.healthchecks}"; # access from the inside
              key = "{{HOMEPAGE_VAR_HEALTHCHECKS_API_KEY}}";
              uuid = "{{HOMEPAGE_VAR_HEALTHCHECKS_duckdns}}";   
            };
          };
        }
        {
          "Adguard" = { 
            icon = "mdi-advertisements-off";
            description = "Bloqueur de publicités et trackers par DNS";
            href = "https://${config.globals.raph-services.adguard.auth.domain}"; # access from the outside
            widget = {
              type = "adguard";
              url = "http://127.0.0.1:${toString config.globals.ports.adguard-frontend}"; # access from the inside
            };
          };
        }
        {
          "Authentik" = {
            icon = "mdi-shield-account";
            description = "Gestionnaire d'identité et d'accès";
            href = "https://auth.${config.globals.server-url}"; # access from the outside
            widget = {
              type = "authentik";
              version = 2;
              key = "{{HOMEPAGE_VAR_AUTHENTIK_API_KEY}}";
              url = "https://auth.${config.globals.server-url}"; # access from the outside with a token
            };
          };
        }
      ];
    }
  ];
}
