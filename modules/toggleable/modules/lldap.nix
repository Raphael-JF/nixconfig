{ config, lib, ... }:

let
  ports = config.globals.ports;
  dataDir = "/data/lldap";
in
{
  users.users.lldap = {
    isSystemUser = true;
    group = "lldap";
  };

  users.groups.lldap = {};

  sops.secrets = lib.genAttrs [
    "lldap-jwt-secret"
    "lldap-key-seed"
    "lldap-admin-password"
  ] (_: {
    owner = "lldap";
    mode = "0400";
    restartUnits = [ "lldap.service" ];
  });

  services.lldap = {
    enable = true;

    settings = {
      ldap_host = "127.0.0.1";
      ldap_port = ports.lldap-ldap;

      http_host = "127.0.0.1";
      http_port = ports.lldap-web;
      http_url = "http://localhost:${toString ports.lldap-web}";

      ldap_base_dn = "dc=raph,dc=local";
      ldap_user_dn = "admin";

      database_url = "sqlite://${dataDir}/users.db?mode=rwc";

      jwt_secret_file =
        config.sops.secrets.lldap-jwt-secret.path;

      ldap_user_pass_file =
        config.sops.secrets.lldap-admin-password.path;

      force_ldap_user_pass_reset = "always";
    };

    environment = {
      LLDAP_KEY_SEED_FILE =
        config.sops.secrets.lldap-key-seed.path;
    };
  };

  systemd.tmpfiles.rules = [
    "d ${dataDir} 0700 lldap lldap -"
  ];

   systemd.services.lldap = {
    unitConfig.RequiresMountsFor = dataDir;

    serviceConfig = {
      DynamicUser = lib.mkForce false;
      User = "lldap";
      Group = "lldap";

      ReadWritePaths = [
        dataDir
      ];
    };
  };
}
