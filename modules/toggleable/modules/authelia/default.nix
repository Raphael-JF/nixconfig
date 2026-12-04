{ config, lib, pkgs, ... }:

let
  ports = config.globals.ports;
  domain = config.globals.server-url;
  authDomain = "auth.${domain}";
  dataDir = "/data/authelia";
  user = "authelia-main";
  protected = config.globals.generated.protected-raph-services;
in
{
  imports = [ 
    ./nginx.nix 
    ./postgresql.nix
    ./headers.nix
  ];
  sops.secrets = lib.genAttrs [
    "authelia-ldap-password"
    "authelia-jwt-secret"
    "authelia-session-secret"
    "authelia-storage-encryption-key"
  ] (_: {
    owner = user;
    group = user;
    mode = "0400";
    restartUnits = [ "authelia-main.service" ];
  });

  services.authelia.instances.main = {
    enable = true;

    secrets = {
      jwtSecretFile =
        config.sops.secrets.authelia-jwt-secret.path;

      sessionSecretFile =
        config.sops.secrets.authelia-session-secret.path;

      storageEncryptionKeyFile =
        config.sops.secrets.authelia-storage-encryption-key.path;
    };

    environmentVariables = {
      AUTHELIA_AUTHENTICATION_BACKEND_LDAP_PASSWORD_FILE =
        config.sops.secrets.authelia-ldap-password.path;
    };

    settings = {
      theme = "auto";
      default_2fa_method = "totp";

      server = {
        address = "tcp://127.0.0.1:${toString ports.authelia}/";
        endpoints.authz."forward-auth" = {
          implementation = "ForwardAuth";

          authn_strategies = [
            { name = "CookieSession"; }
          ];

          headers = {
            "Remote-User".user_attribute = "username";
            "Remote-Groups".user_attribute = "groups";
            "Remote-Name".user_attribute = "display_name";
            "Remote-Email".user_attribute = "email";
            "Remote-UUID".user_attribute = "ldap_uuid";
          };
        };
      };

      log.level = "info";

      authentication_backend = {
        refresh_interval = "1m";
        password_reset.disable = true;

        ldap = {
          implementation = "lldap";
          address =
            "ldap://127.0.0.1:${toString ports.lldap-ldap}";

          base_dn = "dc=raph,dc=local";
          user = "uid=authelia,ou=people,dc=raph,dc=local";
          attributes.extra.entryUUID = {
            name = "ldap_uuid";
            multi_valued = false;
            value_type = "string";
          };
        };
      };

      session = {
        name = "authelia_session";
        same_site = "lax";
        expiration = "12h";
        inactivity = "30m";
        remember_me = "30d";

        cookies = [
          {
            inherit domain;
            authelia_url = "https://${authDomain}";
            default_redirection_url = "https://${authDomain}/authenticated";
          }
        ];
      };

      storage.postgres = {
        address = "unix:///run/postgresql/.s.PGSQL.5432";
        database = user;
        username = user;
      };     

      notifier.filesystem.filename =
        "${dataDir}/notifications.txt";

      access_control = {
        default_policy = "deny";

        rules = [
          {
            domain = [
              domain
              "*.${domain}"
            ];

            subject = [ "group:admins" ];
            policy = "one_factor";
          }
        ] ++ lib.mapAttrsToList (_: service: {
          domain = service.auth.domain;

          subject = map
            (group: "group:${group}")
            service.auth.allowedGroups;

          policy = "one_factor";
        }) protected;
      };
      regulation = {
        max_retries = 5;
        find_time = "2m";
        ban_time = "10m";
      };
    };
  };

  systemd.services.authelia-prepare = {
    description = "Prepare Authelia data directory";

    unitConfig.RequiresMountsFor = "/data";

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };

    script = ''
      ${pkgs.coreutils}/bin/install \
        -d -m 0700 -o ${user} -g ${user} \
        ${dataDir}
    '';
  };

  systemd.services.authelia-main = {
      requires = [
        "lldap.service"
        "authelia-prepare.service"
        "postgresql.service"
      ];

      after = [
        "lldap.service"
        "authelia-prepare.service"
        "postgresql.service"
      ];

    unitConfig.RequiresMountsFor = dataDir;

    serviceConfig.ReadWritePaths = [ dataDir ];
  };
}
