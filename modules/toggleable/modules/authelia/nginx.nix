{ config, lib, ... }:

let
  domain = config.globals.server-url;
  port = config.globals.ports.authelia;

  protected = lib.filterAttrs
    (_: service: service.auth.upstream == null)
    config.globals.generated.protected-raph-services;


  protect = import ./protect.nix { inherit config; };
in
{
  services.nginx.virtualHosts = {
    "auth.${domain}" = {
      forceSSL = true;
      enableACME = true;

      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString port}";
        recommendedProxySettings = true;
      };
    };
  } // lib.mapAttrs'
    (_: service:
      lib.nameValuePair service.auth.domain protect
    )
    protected;
}
