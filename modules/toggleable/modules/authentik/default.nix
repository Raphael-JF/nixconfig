{ config, lib, pkgs, ... }:
let

  domain = config.globals.server-url;
  ports = config.globals.ports;

  blueprintsDir = import ./raph-services/blueprints.nix { inherit pkgs lib config; };

  authentikStateDirName = "authentik";
  authentikStateDir = "/var/lib/${authentikStateDirName}";
  authentikUser = "authentik";
  authentikGroup = "authentik";
  authentikPackage = pkgs.authentik;




  # Configuration that is common to authentik's server and worker processes
  commonEnvironment = {
    AUTHENTIK_POSTGRESQL__HOST = "/run/postgresql";
    AUTHENTIK_POSTGRESQL__NAME = "authentik";
    AUTHENTIK_POSTGRESQL__USER = "authentik";
    AUTHENTIK_BLUEPRINTS_DIR = "${blueprintsDir}";
    AUTHENTIK_LISTEN__TRUSTED_PROXY_CIDRS = "127.0.0.0/8,::1/128";

    AUTHENTIK_STORAGE__FILE__PATH = authentikStateDir;

    AUTHENTIK_SECRET_KEY = "file://${config.sops.secrets.authentik-secret-key.path}";

    AUTHENTIK_LOG_LEVEL = "info";
  };

  serverEnvironment = commonEnvironment // {
    AUTHENTIK_LISTEN__HTTP = "127.0.0.1:${toString ports.authentix-server-http}";
    AUTHENTIK_LISTEN__METRICS = "127.0.0.1:${toString ports.authentix-server-metrics}";
  };

  workerEnvironment = commonEnvironment // {
    AUTHENTIK_LISTEN__HTTP = "127.0.0.1:${toString ports.authentix-worker-http}";
    AUTHENTIK_LISTEN__METRICS = "127.0.0.1:${toString ports.authentix-worker-metrics}";
  };

  # Function to generate the systemd configuration for each role (server or worker).
  authentikSystemdService = role: environment: {
    description = "authentik ${role}";
    wantedBy = [ "multi-user.target" ];
    after = [ "postgresql.service" ];
    requires = [ "postgresql.service" ];


    # `environment` is both the argument name of this function and the NixOS option name to set a
    # systemd services environemnt. Thus, here we simply set the option's value to the argument's value.
    inherit environment;

    # postgresql.service may be started before the database is ready to accept connections. Therefore,
    # check the latter explicitly.
    preStart = ''
      ${config.services.postgresql.package}/bin/pg_isready -h /run/postgresql -d authentik -U authentik
      '';

    serviceConfig = {
      Type = "simple";
      User = authentikUser;
      Group = authentikGroup;
      WorkingDirectory = authentikStateDir;
      StateDirectory = authentikStateDirName;
      StateDirectoryMode = "0750";
      ExecStart = "${authentikPackage}/bin/ak ${role}";
      Restart = "on-failure";
      RestartSec = "10s";
    };
  };
in
{
  imports = [
    ./postgresql.nix
    ./raph-services
  ];
  sops.secrets.authentik-secret-key = {
    # TODO: adjust this to your path
    sopsFile = ./secrets.yaml;
    key = "authentik-secret-key";
    owner = authentikUser;
    group = authentikGroup;
    mode = "0400";
  };

  sops.secrets.authentik-api-key = {
    sopsFile = ./secrets.yaml;
    key = "authentik-api-key";
  };

  # nixpkgs.overlays = [
  #   (_: prev: {
  #     pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
  #       (pyFinal: pyPrev: {
  #         cron-converter = pyPrev.cron-converter.overridePythonAttrs (_: {
  #           version = "1.3.1";
  #           src = prev.fetchFromGitHub {
  #             owner = "Sonic0";
  #             repo = "cron-converter";
  #             rev = "v1.3.1";
  #             hash = "sha256-zNDEBckvSwnqBfNyh5Gv7ICOsPaSx2NKl92ZlyDfukw=";
  #           };
  #           build-system = [ pyFinal.setuptools ];
  #           dependencies = [ pyFinal.python-dateutil ];
  #           postPatch = "";
  #           doCheck = false;
  #         });
  #       })
  #     ];
  #   })
  # ];
  #

  users.groups.${authentikGroup} = { };

  users.users.${authentikUser} = {
    isSystemUser = true;
    group = authentikGroup;
    home = authentikStateDir;
  };

  services.postgresql = {
    ensureDatabases = [ "authentik" ];
    ensureUsers = [
      {
        name = "authentik";
        ensureDBOwnership = true;
      }
    ];
  };

  systemd.services = {
    authentik-server = authentikSystemdService "server" serverEnvironment;
    authentik-worker = authentikSystemdService "worker" workerEnvironment;
  };

  services.nginx = {
    appendHttpConfig = ''
      upstream authentik {
        server 127.0.0.1:${toString ports.authentix-server-http};
        keepalive 10;
      }

      map $http_upgrade $connection_upgrade_keepalive {
        default upgrade;
        ""      "";
      }
    '';
    virtualHosts."_" = {
      default = true;
      rejectSSL = true;
      listenAddresses = [ "0.0.0.0" "[::]" config.globals.server.wg-home-ip ];
      locations."/".return = "444";
      # sinon le renouvellement du certificat de Jellyfin échoue
      locations."^~ /.well-known/acme-challenge/".root = "/var/lib/acme/acme-challenge";
    };

    virtualHosts."auth.${domain}" = {
      forceSSL = true;
      enableACME = true;

      locations."/" = {
        proxyPass = "http://authentik";
        recommendedProxySettings = true;
        proxyWebsockets = true;
      };

    };
    virtualHosts.${domain} = {
      forceSSL = true;
      enableACME = true;

      locations."/".return = "301 https://auth.${domain}$request_uri";
    };



  };  
}
