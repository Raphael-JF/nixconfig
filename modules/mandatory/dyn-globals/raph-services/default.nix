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
      healthcheck = true;
    };

    #server 
    globals.raph-services.duckdns = {
      enable = true;
      systemdUnit = "duckdns.service";
      enableHealthcheck = true;
    };

    #server 
    globals.raph-services.sgbd-deploy = {
      enable = true;
      systemdUnit = "sgbd-deploy.service";
    };

  };
}
