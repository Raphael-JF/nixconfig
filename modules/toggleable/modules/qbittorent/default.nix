{config,lib, ...}:
let ports = config.globals.ports;
  in
{

  imports = [
    ./net-ns.nix
    ./jackett.nix
  ];


  services.qbittorrent = {
    enable = true;
    webuiPort = ports.qbittorrent-frontend;
    torrentingPort = ports.qbittorrent-torrenting;
    user = "qbittorrent";
    group = "qbittorrent";
  };

  sops.secrets.qbittorrent-api-key = {
    restartUnits = [ "homepage-dashboard.service" ];
  };

}
