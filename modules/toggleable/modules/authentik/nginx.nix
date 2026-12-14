{lib, config, ...}:
{
  services.nginx.virtualHosts = lib.genAttrs
  (lib.mapAttrsToList (_: service: service.auth.domain) config.globals.generated.proxy-protected-raph-services)
  (_: {
    forceSSL = true;
    enableACME = true;

    locations."/" = {
      proxyPass = "http://authentik"; # see the upstream defined in appendHttpConfig

      extraConfig = ''
        proxy_http_version 1.1;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header Host $http_host;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $connection_upgrade_keepalive;
      '';
    };
  });
}
