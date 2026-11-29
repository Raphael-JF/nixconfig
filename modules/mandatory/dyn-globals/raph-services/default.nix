{...}:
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
      enableHealthcheck = true;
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

  };
}
