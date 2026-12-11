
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
      # Create namespace
      ip netns add torrent 2>/dev/null || true
      ip -n torrent link set lo up

      # Create veth pair
      if ! ip link show veth-host >/dev/null 2>&1; then
        ip link add veth-host type veth peer name veth-torrent
      fi

      # Move peer into namespace
      if ! ip -n torrent link show veth-torrent >/dev/null 2>&1; then
        ip link set veth-torrent netns torrent
      fi

      # Configure host interface
      ip addr replace 10.200.0.1/30 dev veth-host
      ip link set veth-host up

      # Configure namespace interface
      ip -n torrent addr replace 10.200.0.2/30 dev veth-torrent
      ip -n torrent link set veth-torrent up

      # Route AirVPN endpoint outside WireGuard
      ip -n torrent route replace \
        89.238.167.132/32 via 10.200.0.1 dev veth-torrent

      # Start WireGuard
      if ! ip -n torrent link show wg-torrent >/dev/null 2>&1; then
        ip netns exec torrent \
          wg-quick up ${config.sops.secrets."wireguard/torrent".path}
      fi
    '';
  };

  environment.etc."netns/torrent/resolv.conf".text = "nameserver 10.128.0.1\n";

  systemd.services.qbittorrent = {
    requires = [ "torrent-namespace.service" ];
    after = [ "torrent-namespace.service" ];

    serviceConfig = {
      NetworkNamespacePath = "/run/netns/torrent";
      BindReadOnlyPaths = [
        "/etc/netns/torrent/resolv.conf:/etc/resolv.conf"
        "/var/empty:/run/nscd"
      ];
    };
  };
}
