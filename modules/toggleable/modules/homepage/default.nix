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
    package = pkgs.homepage-dashboard.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        substituteInPlace src/widgets/healthchecks/component.jsx \
          --replace-fail 'new Intl.DateTimeFormat(i18n.language, dateOptions)' \
                         'new Intl.DateTimeFormat("fr-FR", dateOptions)'
      '';
      postInstall = (old.postInstall or "") + ''
        mkdir -p $out/share/homepage/public/images
        cp ${./background.jpg} \
          $out/share/homepage/public/images/background.jpg
      '';
    });

    settings = {
      title = "Raph's Server";
      language = "fr";
      theme = "dark";
      color = "slate";          # slate, zinc, neutral, stone, indigo, violet…
      headerStyle = "boxedWidgets";    # clean | boxed | underlined | boxedWidgets
      cardBlur = "md";          # donne un effet "verre" (surtout avec un fond)
      statusStyle = "dot";      # pastille discrète au lieu du texte "UP"
      useEqualHeights = true;   # cartes alignées
      hideVersion = true;
      quicklaunch = { searchDescriptions = true; };

      background = {
            image = "/images/background.jpg";
            blur = "sm";
            brightness = 50;
            opacity = 70;
      };

      layout = {
        "Médias"          = { style = "row"; columns = 3; icon = "mdi-play-box-multiple"; };
        "Infrastructure"  = { style = "row"; columns = 3; icon = "mdi-server-network"; };
        "Sauvegardes régulières"     = { style = "row"; columns = 3; icon = "mdi-backup-restore"; };
        "Torrenting"      = { style = "row"; columns = 3; icon = "mdi-lan-connect"; };
      };
    };
   widgets = [
      # Titre / texte d'accueil
      { greeting = { text_size = "3xl"; text = "Raph's Server"; }; }

      { datetime = {
          text_size = "xl";
          locale = "fr";
          format = { timeStyle = "short"; dateStyle = "short"; hourCycle = "h23"; };
      }; }

      { resources = {
          label = "Ressources";
          cpu = true;
          memory = true;
          uptime = true;
      }; }

      { resources = {
          label = "Disques";
          disk = [ "/" "/data" "/torrents" ];
      }; }
    ];
  bookmarks = [
    {
      Compte = [
        {
          "Se déconnecter" = [
            {
              href = "https://homepage.${config.globals.server-url}/outpost.goauthentik.io/sign_out";
              target = "_self";
            }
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
      HOMEPAGE_VAR_AUTHENTIK_API_KEY=${config.sops.placeholder."authentik-api-key"}
    '';
    restartUnits = [ "homepage-dashboard.service" ];
  };

  systemd.services.homepage-dashboard.serviceConfig.EnvironmentFile = (
    [ "/etc/homepage-dashboard/homepage.env" ]
  );
}
