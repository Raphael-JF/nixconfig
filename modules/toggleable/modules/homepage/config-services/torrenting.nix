{ config, lib, ... }:

{
  services.homepage-dashboard.services = {
    "Torrenting" = [
      {
        qBittorrent = {
          icon = "qbittorrent.png";
          href = "https://qbittorrent.${config.globals.server-url}";
          description = "Client BitTorrent";

          widget = {
            type = "qbittorrent";
            url = "http://10.200.0.2:${toString config.globals.ports.qbittorrent-frontend}";
            key = "{{HOMEPAGE_VAR_QBITTORRENT_API_KEY}}";
            fields = [ "leech" "download" "seed" "upload" ];
          };
        };
      }
    ];
  };
}
