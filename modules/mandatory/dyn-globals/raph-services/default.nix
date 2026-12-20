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
      domain = "homepage.${config.globals.server-url}";
      upstream = "http://127.0.0.1:${toString config.globals.ports.homepage}";
      allowedGroups = [ "admins" ];
      method = "proxy";
    };

    #server
    recipiz.auth = {
      domain = "recipiz.${config.globals.server-url}";
      upstream = "http://127.0.0.1:${toString config.globals.ports.recipiz-frontend}";
      allowedGroups = [ "admins" "recipiz" ];
      method = "proxy";
    };

    #server
    qbittorrent.auth = {
      domain = "qbittorrent.${config.globals.server-url}";
      upstream = "http://10.200.0.2:${toString config.globals.ports.qbittorrent-frontend}";
      allowedGroups = [ "admins" ];
      method = "proxy";
    };

    adguard.auth = {
      domain = "adguard.${config.globals.server-url}";
      upstream = "http://127.0.0.1:${toString config.globals.ports.adguard-frontend}";
      allowedGroups = [ "admins" ];
      method = "proxy";
    };

    healthchecks.auth = {
      domain = "healthchecks.${config.globals.server-url}";
      upstream = "http://127.0.0.1:${toString config.globals.ports.healthchecks}";
      allowedGroups = [ "admins" ];
      method = "proxy";
    };
  };
}
