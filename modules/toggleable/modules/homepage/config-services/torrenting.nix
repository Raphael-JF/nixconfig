{ config, lib, ... }:

{
  services.homepage-dashboard.services = [
    {
      "Torrenting" = [
        {
          qBittorrent = {
            icon = "qbittorrent.png";
            href = "https://${config.globals.raph-services.qbittorrent.auth.domain}"; # access from the outside
            description = "Client BitTorrent";

            widget = {
              type = "qbittorrent";
              url = "http://10.200.0.2:${toString config.globals.ports.qbittorrent-frontend}"; # access from the inside
              key = "{{HOMEPAGE_VAR_QBITTORRENT_API_KEY}}";
              fields = [ "leech" "download" "seed" "upload" ];
            };
          };
        }
      ];
    }
  ];
}
