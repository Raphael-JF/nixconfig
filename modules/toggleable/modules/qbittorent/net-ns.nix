{ config, pkgs, ... }:

{
  sops.secrets."wireguard/torrent-private-key".sopsFile = ../../../../secrets/airvpn.yaml;
  sops.secrets."wireguard/torrent-psk".sopsFile = ../../../../secrets/airvpn.yaml;

  environment.etc."netns/torrent/resolv.conf".text = "nameserver 10.128.0.1\n";

  # Le namespace + le veth (gardé uniquement pour joindre la WebUI depuis l'hôte)
  systemd.services.torrent-namespace = {
    description = "Create torrent network namespace";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
    path = [ pkgs.iproute2 ];
    script = ''
      ip netns add torrent 2>/dev/null || true
      ip -n torrent link set lo up

      if ! ip link show veth-host >/dev/null 2>&1; then
        ip link add veth-host type veth peer name veth-torrent
      fi
      if ! ip -n torrent link show veth-torrent >/dev/null 2>&1; then
        ip link set veth-torrent netns torrent
      fi

      ip addr replace 10.200.0.1/30 dev veth-host
      ip link set veth-host up
      ip -n torrent addr replace 10.200.0.2/30 dev veth-torrent
      ip -n torrent link set veth-torrent up
    '';
  };

  # Le tunnel : interface dans "torrent", socket UDP dans le namespace principal
  networking.wireguard.interfaces.wg-torrent = {
    interfaceNamespace = "torrent";
    socketNamespace = "init";
    ips = [ "10.137.60.2/32" "fd7d:76ee:e68f:a993:1f3b:4cdf:e038:c4b5/128" ];
    mtu = 1320;
    privateKeyFile = config.sops.secrets."wireguard/torrent-private-key".path;
    peers = [{
      publicKey = "PyLCXAQT8KkM4T+dUsOQfn+Ub3pGxfGlxkIApuig+hk=";
      presharedKeyFile = config.sops.secrets."wireguard/torrent-psk".path;
      endpoint = "gp3.vpn.airdns.org:1637";   # ← le nom d'hôte de ton ancien .conf
      allowedIPs = [ "0.0.0.0/0" "::/0" ];
      persistentKeepalive = 15;
    }];
  };

  systemd.services.wireguard-wg-torrent = {
    requires = [ "torrent-namespace.service" ];
    after = [ "torrent-namespace.service" ];
  };

  systemd.services.qbittorrent = {
    requires = [ "wireguard-wg-torrent.service" ];
    after = [ "wireguard-wg-torrent.service" ];
    unitConfig.RequiresMountsFor = [ "/torrents" ];
    serviceConfig = {
      NetworkNamespacePath = "/run/netns/torrent";
      BindReadOnlyPaths = [
        "/etc/netns/torrent/resolv.conf:/etc/resolv.conf"
        "/var/empty:/run/nscd"
      ];
    };
  };
}
