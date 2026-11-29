{ config, pkgs, ... }:

let
  domain = "dns.${config.globals.server-url}";
in
{
  sops.secrets."adguard-doh-token" = {};

  sops.templates."dnsproxy.yaml" = {
    owner = "root";
    group = "root";
    mode = "0400";

    restartUnits = [ "dnsproxy.service" ];

    content = ''
      listen-addrs:
        - "127.0.0.1"

      listen-ports:
        - 53

      upstream:
        - "https://${domain}/dns-query/${config.sops.placeholder."adguard-doh-token"}"

      bootstrap:
        - "1.1.1.1:53"
        - "9.9.9.9:53"

      fallback:
        - "https://cloudflare-dns.com/dns-query"

      cache: true
    '';
  };

  systemd.services.dnsproxy = {
    description = "AdGuard DNS over HTTPS proxy";

    wantedBy = [ "multi-user.target" ];
    after = [
      "network.target"
      "sops-install-secrets.service"
    ];

    requires = [ "sops-install-secrets.service" ];

    serviceConfig = {
      ExecStart = "${pkgs.dnsproxy}/bin/dnsproxy --config-path=${config.sops.templates."dnsproxy.yaml".path}";

      Restart = "on-failure";
      RestartSec = 5;

      User = "root";
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;

      CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
    };
  };

  networking = {
    nameservers = [ "127.0.0.1" ];
    networkmanager.dns = "none";
  };

  services.resolved.enable = false;
}
