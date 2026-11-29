{ config, ... }:
{
  services.adguardhome = {
    enable = true;
    openFirewall = false;
    mutableSettings = true;

    settings = {
      dns = {
        bind_hosts = [ "${config.globals.server.wg-home-ip}" ];
        port = config.globals.ports.adguard-backend;

        upstream_dns = [
          "https://dns.cloudflare.com/dns-query"
        ];

        bootstrap_dns = [
          "1.1.1.1"
          "1.0.0.1"
        ];
      };
      http.address = "127.0.0.1:${toString config.globals.ports.adguard-frontend}";

      filtering = {
        protection_enabled = true;
        filtering_enabled = true;
      };

      filters = [
        {
          enabled = true;
          url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt";
        }
      ];
    };
  };

  networking.firewall.interfaces."wg-home" = {
    allowedTCPPorts = [ config.globals.ports.adguard-backend ];
    allowedUDPPorts = [ config.globals.ports.adguard-backend ];
  };

  systemd.services.adguardhome = {
    after = [ "wg-quick-wg-home.service" ];
    requires = [ "wg-quick-wg-home.service" ];
  };

  services.adguardhome.settings = {
    http.doh.insecure_enabled = true;

    dns.trusted_proxies = [
      "127.0.0.1/32"
    ];
  };

  sops.secrets."adguard-doh-token" = {};


  sops.templates."adguard-doh-nginx.conf" = {
    owner = config.services.nginx.user;
    group = config.services.nginx.group;
    mode = "0400";
    restartUnits = [ "nginx.service" ];

    content = ''
      location = /dns-query/${config.sops.placeholder."adguard-doh-token"} {
        proxy_pass http://127.0.0.1:${toString config.globals.ports.adguard-frontend}/dns-query;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto $scheme;
      }
    '';
  };

  services.nginx.virtualHosts."dns.${config.globals.server-url}" = {
    enableACME = true;
    forceSSL = true;

    extraConfig = ''
      access_log off;
      error_log /dev/null;

      include ${config.sops.templates."adguard-doh-nginx.conf".path};
    '';

    locations."/" = {
      return = "404";
    };
  };
}
