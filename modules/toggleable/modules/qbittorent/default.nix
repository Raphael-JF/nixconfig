{config,lib, ...}:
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
  
  networking.nat = {
    enable = true;
    externalInterface = "${config.globals.server.network-interface}";

    internalInterfaces = [
      "veth-host"
    ];

    internalIPs = [
      "10.200.0.0/30"
    ];
  };

  networking.firewall = {

  extraForwardRules = lib.mkAfter ''
    iifname "veth-host" oifname "${config.globals.server.network-interface}" accept
  '';
  };

}
