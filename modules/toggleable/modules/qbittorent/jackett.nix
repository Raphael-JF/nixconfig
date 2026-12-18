
{ lib, config, ... }:
{
  services.jackett = {
    enable = true;
    port = config.globals.ports.jackett;
    dataDir = "/var/lib/jackett/.config/Jackett";
  };

  systemd.services.jackett = {
    requires = [ "wireguard-wg-torrent.service" ];
    after = [ "wireguard-wg-torrent.service" ];

    serviceConfig = {
      NetworkNamespacePath = "/run/netns/torrent";
      BindReadOnlyPaths = [
        "/etc/netns/torrent/resolv.conf:/etc/resolv.conf"
        "/var/empty:/run/nscd"
      ];
    };
  };
}
