{ lib, config, ... }:

let
  wg = import ./functions.nix { inherit config lib; };

  laptop = config.globals.laptop;
  homePort = config.globals.ports.wg-server-home;
  server = config.globals.server;
in
lib.mkMerge [
  (wg.mkWgQuick {
    interface = "wg-home";
    address = [ "${server.wg-home-ip}/24" ];
    privateKeySecret = "wg-home-private";
    listenPort = homePort;

    peers = [
      {
        publicKey = lib.strings.trim (
          builtins.readFile ../../../secrets/wireguard-keys/laptop-home.pub
        );
        allowedIPs = [ "${laptop.wg-home-ip}/32" ];
      }
      {
        # iPhone 6s
        publicKey = "prd8hmQ0nVf4kSezaqhPqnqkDZUjooxWwXp8JhKc32E=";
        allowedIPs = [ "10.100.0.3/32" ];
      }
    ];
  })

  {
    sops.secrets."wg-home-private" = {
      sopsFile = ../../../secrets/wireguard-keys/server-home.key;
      format = "binary";
    };

    boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

    networking.nat = {
      enable = true;
      externalInterface = config.globals.server.network-interface;
      internalInterfaces = [ "wg-home" ];
      internalIPs = [ "10.100.0.0/24" ];
    };

    networking.firewall = {
      allowedUDPPorts = [ homePort ];

      # Le NAT et le forwarding restent propres à ce serveur.
      extraForwardRules = ''
        iifname "wg-home" oifname "${config.globals.server.network-interface}" accept
      '';
    };
  }
]
