{ config, pkgs, ... }:

{
  sops.secrets."wireguard/wg-torrent.conf" = {
    sopsFile = ../../../../secrets/airvpn.conf.enc;
    format = "binary";
    path = "/run/secrets/wireguard/torrent";
  };

  systemd.services.torrent-namespace = {
    description = "Create torrent network namespace";

    wantedBy = [ "multi-user.target" ];

    before = [ "qbittorrent.service" ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };

    path = [
      pkgs.iproute2
      pkgs.wireguard-tools
    ];

    script = ''
      ip netns add torrent 2>/dev/null || true
      ip -n torrent link set lo up

      if ! ip -n torrent link show wg-torrent >/dev/null 2>&1; then
        ip netns exec torrent \
          wg-quick up ${config.sops.secrets."wireguard/wg-torrent.conf".path}
      fi
    '';
  };

  systemd.services.qbittorrent = {
    requires = [
      "torrent-namespace.service"
    ];

    after = [
      "torrent-namespace.service"
    ];

    serviceConfig.NetworkNamespacePath = "/run/netns/torrent";
  };
}
