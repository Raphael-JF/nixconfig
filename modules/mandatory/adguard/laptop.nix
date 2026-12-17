{ config, pkgs, lib, ... }:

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

# when server will be online, change upstream to this
# - "https://${domain}/dns-query/${config.sops.placeholder."adguard-doh-token"}"
    content = ''
      listen-addrs:
        - "127.0.0.1"

      listen-ports:
        - 53

      upstream:
        - "https://dns.quad9.net/dns-query"

      bootstrap:
        - "1.1.1.1:53"
        - "9.9.9.9:53"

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

    networkmanager = {
      # Never import DNS settings from arbitrary networks.
      dns = lib.mkForce "none";
      settings.main."systemd-resolved" = false;

      dispatcherScripts = [{
        type = "basic";
        source = pkgs.writeShellScript "bordeaux-inp-split-dns" ''
          set -eu

          # Only the existing Bordeaux-INP Wi-Fi profile is trusted.
          [ "''${CONNECTION_UUID:-}" = "c0f024f1-444b-4b49-a2ea-b604e101110c" ] || exit 0

          case "$2" in
            up|dhcp4-change)
              ${pkgs.systemd}/bin/resolvectl default-route "$1" no
              ${pkgs.systemd}/bin/resolvectl domain "$1" '~bordeaux-inp.fr'
              ${pkgs.systemd}/bin/resolvectl dns "$1" 10.210.18.138
              ${pkgs.systemd}/bin/resolvectl flush-caches
              ;;
            down)
              ${pkgs.systemd}/bin/resolvectl revert "$1" || true
              ${pkgs.systemd}/bin/resolvectl flush-caches
              ;;
          esac
        '';
      }];
    };
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      Domains = [ "~." ];
      FallbackDNS = "";
      LLMNR = false;
      MulticastDNS = false;
    };
  };
}
