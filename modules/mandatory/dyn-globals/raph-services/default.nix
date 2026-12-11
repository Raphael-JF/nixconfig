{ config, ...}:
{
  imports = [
    ./options.nix
    ./icloud.nix
  ];

  globals.raph-services = {

    # laptop & desktop
    usbmuxd-restart-on-iphone.aliases = {
      enable = true;
      systemdUnit = "usbmuxd-restart-on-iphone.service";
    };

    # server
    server-btrbk.aliases = {
      enable = true;
      systemdUnit = "server-btrbk.service";
      enableHealthcheck = true; 
    };
    
    # server
    nextcloud-update-cache.aliases = {
      systemdUnit = "nextcloud-update-cache.service";
    };

    #server 
    duckdns.aliases = {
      enable = true;
      systemdUnit = "duckdns.service";
      enableHealthcheck = true;
    };

    #server 
    sgbd-deploy.aliases = {
      enable = true;
      systemdUnit = "sgbd-deploy.service";
    };

    #server
    homepage.auth = {
      enable = true;

      domain = config.globals.server-url;

      upstream =
        "http://127.0.0.1:${toString config.globals.ports.homepage}";

      allowedGroups = [ "admins" ];

      authMode = "required";
    };

    #server
    recipiz.auth = {
      enable = true;

      domain = "recipiz.${config.globals.server-url}";

      upstream =
        "http://127.0.0.1:${toString config.globals.ports.recipiz-frontend}";

      allowedGroups = [ "admins" "recipiz" ];

      authMode = "optional";
    };


    #server
    qbittorrent.auth = {
      enable = true;

      domain = "qbittorrent.${config.globals.server-url}";

      upstream =
        "http://10.200.0.2:${toString config.globals.ports.qbittorrent-frontend}";

      allowedGroups = [ "admins" ];

      authMode = "required";
    };
  };
}
