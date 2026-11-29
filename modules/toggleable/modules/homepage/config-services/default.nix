{ config, ...}:
{
  imports = [ 
    ./icloud-backup.nix 
    ./duckdns.nix
    ./server-btrbk.nix
  ];

  services.homepage-dashboard.services = [
    { 
      "Médias" = [
        {
          Nextcloud = {
            icon = "nextcloud.png";
            href = "https://files.${config.globals.server-url}/apps/files/files";
            container = "nextcloud";
            description = "Stockage de fichiers cloud privé";
            widget = {
              type = "nextcloud";
              url = "https://files.${config.globals.server-url}";
              username = "raph";
              password = "{{HOMEPAGE_VAR_NEXTCLOUD_PASSWORD}}";
              fields = [ "freespace" "numfiles" "numshares" ];
           };
          };
        }
        {
          Recettes = {
            href = "https://recipiz.${config.globals.server-url}";
            siteMonitor = "https://recipiz.${config.globals.server-url}";
          };
        }
        {
          Adguard = { 
            icon = "mdi-advertisements-off";
            widget = {
              type = "adguard";
              url = "http://127.0.0.1:${toString config.globals.ports.adguard-frontend}";
              # username = "admin";
              # password = "{{HOMEPAGE_VAR_ADGUARD_PASSWORD}}";
            };
          };
        }
      ];
    }
  ];
}
