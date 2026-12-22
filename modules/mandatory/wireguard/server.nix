{ lib, config, ... }:

let
  wg = import ./functions.nix { inherit config lib; };

  homePort = config.globals.ports.wg-server-home;

  laptop = config.globals.laptop;
  iphone = config.globals.iphone;
  server = config.globals.server;
  desktop = config.globals.desktop;

in
lib.mkMerge [
  (wg.mkWgQuick {
    interface = "wg-home";
    address = [ "${server.wg-home-ip}/24" ];
    privateKeySecret = "server-wg-home";
    listenPort = homePort;

    peers = [
      {
        # laptop
        publicKey = wg.pub ./keys/laptop-home.pub;
        allowedIPs = [ "${laptop.wg-home-ip}/32" ];
      }
      {
        # iPhone 6s
        publicKey = wg.pub ./keys/iphone-home.pub;
        allowedIPs = [ "${iphone.wg-home-ip}/32" ];
      }
      {
        # desktop
        publicKey = wg.pub ./keys/desktop-home.pub;
        allowedIPs = [ "${desktop.wg-home-ip}/32" ];
      }
      {
        # pote
        publicKey = wg.pub ./keys/egide-home.pub;
        allowedIPs = [ "10.100.0.5/32" ];
      }
    ];
  })
  {

    sops.secrets."server-wg-home" = {
      sopsFile = ./keys/server-home.key;
      format = "binary";
    };

    boot.kernel.sysctl."net.ipv4.ip_forward" = lib.mkForce 1;

    networking.nat = {
      enable = true;
      externalInterface = config.globals.server.network-interface; # the destination
      internalInterfaces = [ "wg-home" ]; # the source
      internalIPs = [ "10.100.0.0/24" ]; # the source IP range to NAT : every packet from the source that goes toward the destination is masqueraded as packet from the server's IP address but the server knows the original source IP and can route back to it.
    };

    networking.firewall = {
      allowedUDPPorts = [ homePort ];

      # first, allow traffic from wg-home to the server's network interface and to itself
      # then, allow traffic from wg-home to wg-home (for peer-to-peer communication) (not quite used but good to have)
      extraForwardRules = ''
        iifname "wg-home" oifname "${config.globals.server.network-interface}" accept
        iifname "wg-home" oifname "wg-home" accept 
      '';
    };
  }
]
