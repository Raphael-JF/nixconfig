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
    
    sops.secrets.nextcloud-password = {};

    systemd.tmpfiles.rules = [
        "d /data/nextcloud/nextcloud 0755 nextcloud nextcloud -"
        "d /data/nextcloud/nextcloud/data 0755 nextcloud nextcloud -"
    ];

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
      extraApps = {
        inherit (config.services.nextcloud.package.packages.apps)
        user_oidc;
      };
      extraAppsEnable = true;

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

    systemd.services.nextcloud-oidc-setup = {
      description = "Configure Nextcloud OIDC provider";

      wantedBy = [ "multi-user.target" ];
      after = [ "nextcloud-setup.service" ];
      requires = [ "nextcloud-setup.service" ];

      serviceConfig = {
        Type = "oneshot";
        User = "nextcloud";
        Group = "nextcloud";
      };

      path = [ pkgs.coreutils ];

      script = ''
        set -euo pipefail

        ${config.services.nextcloud.occ}/bin/nextcloud-occ \
          user_oidc:provider authelia \
          --clientid="nextcloud" \
          --clientsecret-file=${config.sops.secrets.nextcloud-oidc-client-secret.path} \
          --discoveryuri="https://auth.${config.globals.server-url}/.well-known/openid-configuration" \
          --scope="openid profile email groups" \
          --mapping-uid="preferred_username" \
          --mapping-display-name="name" \
          --mapping-email="email" \
          --mapping-groups="groups" \
          --group-whitelist-regex="/^nextcloud$/" \
          --group-restrict-login-to-whitelist="1" \
          --unique-uid=0 \
          --no-interaction
      '';
    };
  };
}
