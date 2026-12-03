{ config, lib, inputs, ... }:

let
  ports = config.globals.ports;
  domain = config.globals.server-url;

  authelia =
    config.services.authelia.instances.main.settings;

  protected =
    config.globals.generated.protected-raph-services;

  gatewayServices = lib.filterAttrs
    (_: service: service.auth.upstream != null)
    protected;
in
{
  imports = [
    inputs.auth-backend.nixosModules.default
  ];

  services.auth-backend = {
    enable = true;

    port = ports.auth-backend;

    authelia = {
      url = "http://127.0.0.1:${toString ports.authelia}";
      portalUrl = "https://auth.${domain}/";
      cookieName = authelia.session.name;
    };

    services = lib.mapAttrs
      (_: service: {
        inherit (service.auth)
          domain
          upstream
          allowedGroups
          authMode;
      })
      gatewayServices;
  };

  systemd.services.auth-backend = {
    after = [ "authelia-main.service" ];
    wants = [ "authelia-main.service" ];
  };

  services.nginx = {
    enable = true;
    virtualHosts = lib.mapAttrs'
    (_: service:
      lib.nameValuePair service.auth.domain {
        enableACME = true;
        forceSSL = true;

        locations."/" = {
          proxyPass =
            "http://127.0.0.1:${toString ports.auth-backend}";

          recommendedProxySettings = false;

          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Forwarded-Host $host;
            proxy_set_header X-Forwarded-Proto https;
            proxy_set_header X-Forwarded-Port 443;
            proxy_set_header Connection "";

            proxy_http_version 1.1;
            proxy_cache off;

            add_header Cache-Control "private, no-store" always;
          '';
        };
      }
    )
    gatewayServices;
  };
}
