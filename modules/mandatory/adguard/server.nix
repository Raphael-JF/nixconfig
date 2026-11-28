{ globals, ... }:
{
  services.adguardhome = {
    enable = true;
    host = "127.0.0.1";
    port = globals.ports.adguard-frontend;

    openFirewall = false;
    mutableSettings = true;

    settings = {
      dns = {
        bind_hosts = [ "${globals.server.wg-home-ip}" ];
        port = globals.ports.adguard-backend;

        upstream_dns = [
          "https://dns.cloudflare.com/dns-query"
        ];

        bootstrap_dns = [
          "1.1.1.1"
          "1.0.0.1"
        ];
      };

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
    allowedTCPPorts = [ globals.ports.adguard-backend ];
    allowedUDPPorts = [ globals.ports.adguard-backend ];
  };

  systemd.services.adguardhome = {
    after = [ "wg-quick-wg-home.service" ];
    requires = [ "wg-quick-wg-home.service" ];
  };
}
