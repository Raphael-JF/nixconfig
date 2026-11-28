{ config, ... }:
{
  services.nginx.virtualHosts."files.${config.globals.server-url}" = {
    forceSSL = true;
    enableACME = true;
  };
}
