{ config,   lib, pkgs, ... }:

let
  port = config.globals.ports.homepage;
in
{
  imports  = [
    ./config-services
  ];

  security.acme = {
    acceptTerms = true;
    defaults.email = "raphaeljontef@hotmail.com";
  };

  services.nginx = {
    enable = true;

    virtualHosts."${config.globals.server-url}" = {
      enableACME = true;
      forceSSL = true;

      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString port}";
        recommendedProxySettings = true;

        extraConfig = ''
          proxy_set_header Cookie "";
          add_header Cache-Control "private, no-store" always;
        '';
      };
    };
  };

  services.homepage-dashboard = {
    enable = true;
    listenPort = port;
    openFirewall = false;
    allowedHosts = config.globals.server-url;

    settings = {
      title = "Raph's Server";
      language = "fr";
      theme = "dark";
    };

    bookmarks = [
      {
        Compte = [
          {
            "Se déconnecter" = [ { href = "https://auth.${config.globals.server-url}/logout"; } ];
          }
        ];
      }
    ];
    
  };

  systemd.services.homepage-dashboard = {
    environment.HOSTNAME = "127.0.0.1";
  };



  networking.firewall.allowedTCPPorts = [
    config.globals.ports.http 
    config.globals.ports.https
  ];

  sops.templates."homepage.env" = {
    path = "/etc/homepage-dashboard/homepage.env";
    owner = "root";
    group = "root";
    mode = "0400";
    content = ''
      HOMEPAGE_VAR_HEALTHCHECKS_API_KEY=${config.sops.placeholder."healthchecks-api-key"}
      HOMEPAGE_VAR_NEXTCLOUD_PASSWORD=${config.sops.placeholder."nextcloud-password"}

      ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: _:
        "HOMEPAGE_VAR_HEALTHCHECKS_${lib.replaceStrings ["-"] ["_"] name}=${config.sops.placeholder."healthchecks-uuid-${name}"}"
      ) config.globals.generated.checked-raph-services)}
    '';
    restartUnits = [ "homepage-dashboard.service" ];
  };

  systemd.services.homepage-dashboard.serviceConfig.EnvironmentFile = (
    [ "/etc/homepage-dashboard/homepage.env" ]
  );
}
