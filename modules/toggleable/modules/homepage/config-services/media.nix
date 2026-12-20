{config, ...}:
{
  services.homepage-dashboard.services = [
    { 
      "Médias" = [
        {
          Nextcloud = {
            icon = "nextcloud.png";
            href = "https://${config.globals.raph-services.nextcloud.domain}/apps/files/files";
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
      ];
    }
  ];
}
