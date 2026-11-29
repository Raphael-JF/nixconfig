{ config, ... }:

let
  domain = config.globals.server-url;
  port = config.globals.ports.authelia;
in
{
  services.nginx.virtualHosts."auth.${domain}" = {
    forceSSL = true;
    enableACME = true;

    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      recommendedProxySettings = true;
    };
  };
}
