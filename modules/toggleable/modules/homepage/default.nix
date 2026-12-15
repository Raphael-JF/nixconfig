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


  services.homepage-dashboard = {
    enable = true;
    listenPort = port;
    openFirewall = false;
    allowedHosts = "homepage.${config.globals.server-url}";

    settings = {
      title = "Raph's Server";
      language = "fr";
      theme = "dark";
    };

    bookmarks = [
      {
        Compte = [
          {
            "Se déconnecter" = [
              { href = "https://homepage.${config.globals.server-url}/outpost.goauthentik.io/sign_out"; }
            ];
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

      HOMEPAGE_VAR_QBITTORRENT_API_KEY=${config.sops.placeholder."qbittorrent-api-key"}
    '';
    restartUnits = [ "homepage-dashboard.service" ];
  };

  systemd.services.homepage-dashboard.serviceConfig.EnvironmentFile = (
    [ "/etc/homepage-dashboard/homepage.env" ]
  );
}
