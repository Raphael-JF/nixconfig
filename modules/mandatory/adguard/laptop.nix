{ lib, config, pkgs, ... }:

let
  domain = "dns.${config.globals.server-url}";

  # "on" : AdGuard sur toutes les interfaces ; "off" : DNS normal
   adguardDns = pkgs.writeShellApplication {
    name = "adguard-dns-links";

    runtimeInputs = [
      pkgs.networkmanager
      pkgs.systemd
      pkgs.gawk
      pkgs.iproute2
    ];

    text = ''
      nmcli -t -f DEVICE,STATE device status \
        | awk -F: '$1 != "lo" && $1 != "wg-home" && $2 ~ /^connected/ {print $1}' \
        | while read -r dev; do
            if [ "$1" = on ] && ! ip link show wg-home >/dev/null 2>&1; then              
              resolvectl dns "$dev" 127.0.0.1
              resolvectl domain "$dev" '~.'
            else
              resolvectl revert "$dev"
            fi
          done

      # à l'arrêt, NetworkManager republie ses DNS
      if [ "$1" = off ]; then
        nmcli general reload dns-full
      fi


      resolvectl flush-caches
    '';
  };
in
{
  sops.secrets."adguard-doh-token" = {};

  sops.templates."dnsproxy.yaml" = {
    restartUnits = [ "adguard-dns.service" ];
    content = ''
      listen-addrs:
        - "127.0.0.1"
      listen-ports:
        - 53
      upstream:
        - "https://${domain}/dns-query/${config.sops.placeholder."adguard-doh-token"}"
      # Secours optionnel, seulement si AdGuard échoue
      fallback:
        - "https://dns.quad9.net/dns-query"
      bootstrap:
        - "1.1.1.1:53"
        - "9.9.9.9:53"
      cache: true
    '';
  };

  systemd.services.adguard-dns = {
    description = "AdGuard DNS";
    wantedBy = [ "multi-user.target" ];
    after = [
      "sops-install-secrets.service"
      "systemd-resolved.service"
      "NetworkManager.service"
    ];
    requires = [ "sops-install-secrets.service" ];

    serviceConfig = {
      LoadCredential = "dnsproxy.yaml:${config.sops.templates."dnsproxy.yaml".path}";
      ExecStart = "${pkgs.dnsproxy}/bin/dnsproxy --config-path=%d/dnsproxy.yaml";
      # "+" : exécuté en root malgré DynamicUser
      ExecStartPost = "+${lib.getExe adguardDns} on";
      ExecStopPost = "+${lib.getExe adguardDns} off";      Restart = "on-failure";
      RestartSec = 5;

      DynamicUser = true;
      AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
      CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
    };
  };

  networking.networkmanager = {
    dns = "systemd-resolved";

    dispatcherScripts = [{
      type = "basic";
      source = pkgs.writeShellScript "adguard-dns-dispatcher" ''
        case "$2" in
          up|down|vpn-up|vpn-down|dhcp4-change|dhcp6-change|reapply)
            if ${pkgs.systemd}/bin/systemctl is-active --quiet adguard-dns.service; then
              ${lib.getExe adguardDns} on
            fi
            ;;
        esac
      '';
    }];
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      FallbackDNS = "";
      LLMNR = false;
      MulticastDNS = false;
    };
  };
}
