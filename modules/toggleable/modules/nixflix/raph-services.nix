{ config, lib, ... }:
let
  ns = config.vpnNamespaces.torrent.namespaceAddress;
  url = config.globals.server-url;
  mk = name: port: {
    auth = {
      domain = "${name}.${url}";
      upstream = "http://${ns}:${toString port}";
      allowedGroups = [ "admins" ];
      method = "proxy";
    };
  };
in {
  globals.raph-services = {
    qbittorrent = mk "qbittorrent" config.globals.ports.qbittorrent-frontend;
    sonarr      = mk "sonarr"   config.nixflix.sonarr.config.hostConfig.port;
    radarr      = mk "radarr"   config.nixflix.radarr.config.hostConfig.port;
    prowlarr    = mk "prowlarr" config.nixflix.prowlarr.config.hostConfig.port;
    seerr       = mk "seerr" config.nixflix.seerr.port;  
    bazarr = mk "bazarr" config.globals.ports.bazarr;
  };

  services.nginx.virtualHosts."jellyfin.${config.globals.server-url}" = {
    listenAddresses = [ config.globals.server.wg-home-ip ];
    forceSSL = true;
    enableACME = true;
    locations."/" = {
      proxyPass = "http://${ns}:${toString config.globals.ports.jellyfin}";
      proxyWebsockets = true;
      recommendedProxySettings = true;
    };
  };

}
