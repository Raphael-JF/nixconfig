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
}
