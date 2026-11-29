{ config, lib, pkgs, ... }:
let
  user = "recipiz-account-broker";
  ports = config.globals.ports;
  cfg = config.services.recipizRegistration;
in
{
  options.services.recipizRegistration = {
    mailFrom = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Verified sender address for public account registration. Null disables public registration.";
    };
    sendmail = lib.mkOption {
      type = lib.types.str;
      default = "/run/current-system/sw/bin/sendmail";
      description = "Absolute path to a configured sendmail-compatible mail transport.";
    };
  };
  config = {
    users.users.${user} = {
      isSystemUser = true;
      group = "recipiz";
    };
    systemd.services.recipiz-account-broker = {
      description = "Isolated Recipiz LLDAP account broker";
      wantedBy = [ "multi-user.target" ];
      after = [ "lldap.service" "sops-install-secrets.service" ];
      requires = [ "lldap.service" ];
      environment = {
        LLDAP_HTTP = "http://127.0.0.1:${toString ports.lldap-web}";
        LLDAP_LDAP = "ldap://127.0.0.1:${toString ports.lldap-ldap}";
        LLDAP_BASE = "dc=raph,dc=local";
        SENDMAIL = cfg.sendmail;
        MAIL_FROM = if cfg.mailFrom == null then "" else cfg.mailFrom;
        LDAPPASSWD = "${pkgs.openldap}/bin/ldappasswd";
      };
      serviceConfig = {
        User = user;
        Group = "recipiz";
        RuntimeDirectory = "recipiz-account-broker";
        RuntimeDirectoryMode = "0750";
        UMask = "0077";
        LoadCredential = [
          "lldap-admin:${config.sops.secrets.lldap-admin-password.path}"
          "lldap-readonly:${config.sops.secrets.authelia-ldap-password.path}"
        ];
        ExecStart = "${pkgs.python3}/bin/python ${./recipiz-account-broker.py}";
        Restart = "on-failure";
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        RestrictAddressFamilies = [ "AF_UNIX" "AF_INET" "AF_INET6" ];
      };
    };
    systemd.services.recipiz-backend = {
      after = [ "recipiz-account-broker.service" ];
      requires = [ "recipiz-account-broker.service" ];
    };
  };
}
