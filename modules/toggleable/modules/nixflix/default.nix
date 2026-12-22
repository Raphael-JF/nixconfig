{ config, lib, ... }:
let
  ports = config.globals.ports;
  secret = name: { _secret = config.sops.secrets.${name}.path; };
in
{
  imports = [ ./raph-services.nix ];

  sops.secrets = {
    # déplacé depuis l'ancien qbittorent/default.nix, inchangé
    qbittorrent-api-key.restartUnits = [ "homepage-dashboard.service" ];

    airvpn-conf = {
      sopsFile = ../../../../secrets/airvpn.conf.enc;
      format = "binary";
    };
  } // lib.genAttrs [
    "sonarr-api-key" "sonarr-password"
    "radarr-api-key" "radarr-password"
    "prowlarr-api-key" "prowlarr-password"
    "seerr-api-key"
    "jellyfin-api-key" "jellyfin-admin-password"
    "qbittorrent-password"
  ] (_: { sopsFile = ./secrets.yaml; });

  nixflix = {
    enable = true;
    postgres.enable = true;
    mediaDir = "/torrents/media";
    downloadsDir = "/torrents/downloads";
    mediaUsers = [ "raph" ];
    serviceDependencies = [ "unlock-cryptssd.service" "torrents.mount" ];

    vpn = {
      enable = true;
      namespace = "torrent";
      wgConfFile = config.sops.secrets.airvpn-conf.path;
      allowedIngress = [ ];
      allowedTCPPorts = [ ports.qbittorrent-torrenting ];
      allowedUDPPorts = [ ports.qbittorrent-torrenting ];
    };

    torrentClients.qbittorrent = {
      enable = true;
      webuiPort = ports.qbittorrent-frontend;
      torrentingPort = ports.qbittorrent-torrenting;
      # password = { _secret = config.sops.secrets.qbittorrent-password.path; };
      serverConfig.Preferences.WebUI = {
        # Username = "raph";
        # Password_PBKDF2 = "@ByteArray(zOD+diJc6QyKIibZG6MKbQ==:VCH7oIzEYEq++Zgj/YwSKZQjG9eBoYrBdqkdmtT6JM7IsXfSglY6YN05KbIaYOp+rm8G8u7ZEn0lh0uAL1FBHg==)";
        AuthSubnetWhitelistEnabled = true;
        AuthSubnetWhitelist = "192.168.15.0/24";
      };
    };

    sonarr = {
      enable = true;
      vpn.enable = true;
      config = {
        apiKey = secret "sonarr-api-key";
        hostConfig.password = secret "sonarr-password";
        hostConfig.authenticationMethod = "external";
      };
    };
    radarr = {
      enable = true;
      vpn.enable = true;
      config = {
        hostConfig.password = secret "radarr-password";
        apiKey = secret "radarr-api-key";
        hostConfig.authenticationMethod = "external";
      };
    };
    prowlarr = {
      enable = true;
      vpn.enable = true;
      config = {
        hostConfig.password = secret "prowlarr-password";
        apiKey = secret "prowlarr-api-key";
        hostConfig.authenticationMethod = "external";
        indexers = [
          # { name = "1337x"; tags = [ "flaresolverr" ]; }
          { name =  "The Pirate Bay"; }
          # { name =  "EZTV"; tags = [ "flaresolverr" ];  }
          # { name = "kickasstorrents.to"; tags = [ "flaresolverr" ]; }
          { name = "LimeTorrents"; }
          { name = "Nyaa.si"; }

        ];
      };
    };
    flaresolverr.enable = true;

    seerr = {
      enable = true;
      vpn.enable = true;
      apiKey = secret "seerr-api-key";
    };

    jellyfin = {
      enable = true;
      vpn.enable = true;
      apiKey = secret "jellyfin-api-key";
      users = {
        raph = {
          mutable = false;
          policy.isAdministrator = true;
          password = secret "jellyfin-admin-password";
        };
        egide = {
          mutable = true;
          policy.isAdministrator = false;
          password = secret "jellyfin-admin-password";
        };
      };
      encoding = {
        hardwareAccelerationType = "vaapi";
        enableHardwareEncoding = true;
      };
      network.knownProxies = [ config.vpnNamespaces.torrent.bridgeAddress ];
    };
  };

  users.users.jellyfin.extraGroups = [ "render" "video" ]; # for igpu usage

  services.bazarr = {
    enable = true;
    dataDir = "/var/lib/bazarr";
  };
  users.users.bazarr.extraGroups = [ "media" ];
  systemd.services.bazarr.serviceConfig.SupplementaryGroups = [ "media" ];

  systemd.services.bazarr.vpnConfinement = {
    enable = true;
    vpnNamespace = "torrent";
  };

  vpnNamespaces.torrent.portMappings = [{
    from = config.globals.ports.bazarr;
    to = config.globals.ports.bazarr;
    protocol = "tcp";
  }];
}
