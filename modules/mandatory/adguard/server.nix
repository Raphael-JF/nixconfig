{ ... }:
{
  services.adguardhome = {
    enable = true;
    host = "127.0.0.1";
    port = 3003;

    openFirewall = false;
    mutableSettings = true;

    settings = {
      dns = {
        bind_hosts = [ "10.100.0.1" ];
        port = 53;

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
    allowedTCPPorts = [ 53 ];
    allowedUDPPorts = [ 53 ];
  };

  systemd.services.adguardhome = {
    after = [ "wg-quick-wg-home.service" ];
    requires = [ "wg-quick-wg-home.service" ];
  };
}
