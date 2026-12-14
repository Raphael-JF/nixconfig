{ lib, config, ... }:

let
  proxyProtected = config.globals.generated.proxy-protected-raph-services //
    {
    "https://auth.${config.globals.server-url}" = 
        { auth.domain = "auth.${config.globals.server-url}"; };
    };
in
{
  services.nginx.virtualHosts = lib.genAttrs
    (lib.mapAttrsToList (_: service: service.auth.domain) proxyProtected)
    (_: {
      forceSSL = true;
      enableACME = true;

      locations."/" = {
        proxyPass = "http://authentik";

        extraConfig = ''
          proxy_http_version 1.1;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header Host $host;
          proxy_set_header Upgrade $http_upgrade;
          proxy_set_header Connection $connection_upgrade_keepalive;
        '';
      };
    });
}
