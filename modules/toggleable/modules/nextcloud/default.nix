{ config, pkgs, options, ... }:
{
  imports = [ 
    ./nginx.nix
    ./postgresql.nix
    ./fail2ban.nix
  ];
  config =
  {
    sops.secrets.nextcloud-oidc-client-secret = {
      sopsFile = ./secrets.yaml;
      key = "nextcloud-oidc-client-secret";
      owner = "nextcloud";
      group = "nextcloud";
      mode = "0400";
    };

    services.nextcloud = {
      enable = true;
      package = pkgs.nextcloud35;
      hostName = "files.${config.globals.server-url}";
      https = true;      
      datadir = "/data/nextcloud";
      configureRedis = true; 

      phpOptions = {
        "opcache.interned_strings_buffer" = "10";
      };

      settings = {
        maintenance_window_start = 1;
        default_phone_region = "FR";
        enabledPreviewProviders = options.services.nextcloud.settings.type.emptyValue.value.enabledPreviewProviders ++ [ "OC\\Preview\\HEIC" ];
      };

      config = {
        dbtype = "pgsql";
        dbname = "nextcloud";
        dbuser = "nextcloud";
        dbhost = "/run/postgresql";
      };
    };

    # Icloud photos inside nextcloud
    users.users."nextcloud".extraGroups = [ "icloudPhotos" ];
    
    systemd.services.nextcloud-update-cache = {
      description = "Update Nextcloud's file cache";

      serviceConfig = {
        Type = "oneshot";
        User = "root";
      };

      script = ''    
        ${config.services.nextcloud.occ}/bin/nextcloud-occ files:scan --all'';
    };

    systemd.tmpfiles.rules = [
        "d /data/nextcloud/nextcloud 0755 nextcloud nextcloud -"
        "d /data/nextcloud/nextcloud/data 0755 nextcloud nextcloud -"
    ];
  };
}
