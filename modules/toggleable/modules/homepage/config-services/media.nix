{config, ...}:
{
  services.homepage-dashboard.services = [
    { 
      "Médias" = [
        {
          Nextcloud = {
            icon = "nextcloud.png";
            href = "https://files.${config.globals.server-url}/apps/files/files"; # acces from the outside
            container = "nextcloud";
            description = "Stockage de fichiers cloud privé";
            widget = {
              type = "nextcloud";
              url = "https://files.${config.globals.server-url}"; # same
              username = "raph";
              password = "{{HOMEPAGE_VAR_NEXTCLOUD_PASSWORD}}";
              fields = [ "freespace" "numfiles" "numshares" ];
           };
          };
        }
        {
          Recettes = {
            href = "https://${config.globals.raph-services.recipiz.auth.domain}"; # acces from the outside
            description = "Mes recettes de cuisine";
            siteMonitor = "https://${config.globals.raph-services.recipiz.auth.domain}"; # same
          };
        }
      ];
    }
  ];
}
