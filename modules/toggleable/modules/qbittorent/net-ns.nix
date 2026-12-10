{ config, pkgs, ... }:

{
  sops.secrets."wireguard/torrent" = {
    sopsFile = ../../../../secrets/airvpn.conf.enc;
    format = "binary";
    path = "/run/secrets/wireguard/wg-torrent.conf";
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
      # Create network namespace
      ip netns add torrent 2>/dev/null || true

      # Bring loopback up
      ip -n torrent link set lo up

      # Configure WireGuard if not already running
      if ! ip -n torrent link show wg-torrent >/dev/null 2>&1; then
        ip netns exec torrent \
          wg-quick up ${config.sops.secrets."wireguard/torrent".path}
      fi

      # Create veth pair if it doesn't exist on the host
      if ! ip link show veth-host >/dev/null 2>&1; then
        ip link add veth-host type veth peer name veth-torrent
      fi

      # Move veth-torrent into the namespace if necessary
      if ! ip -n torrent link show veth-torrent >/dev/null 2>&1; then
        ip link set veth-torrent netns torrent
      fi

      # Host
      ip addr add 10.200.0.1/30 dev veth-host
      ip link set veth-host up

      # Namespace
      ip -n torrent addr add 10.200.0.2/30 dev veth-torrent
      ip -n torrent link set veth-torrent up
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
