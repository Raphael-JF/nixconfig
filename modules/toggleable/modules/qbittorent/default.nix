{config, ...}:
let ports = config.globals.ports;
  in
{

  imports = [
    ./net-ns.nix
  ];
  services.qbittorrent = {
    enable = true;
    openFirewall = true;
    webuiPort = ports.qbittorrent-frontend;
    torrentingPort = ports.qbittorrent-torrenting;
    user = "qbittorrent";
    group = "qbittorrent";
  };

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ ports.qbittorrent-torrenting ];
    allowedUDPPorts = [ ports.qbittorrent-torrenting ];
  };

}
