{ lib, config, ... }:

let
  wg = import ./functions.nix { inherit config lib; };

  laptop = config.globals.laptop;
  desktop = config.globals.desktop;
  gamingPort = config.globals.ports.wg-desktop-gaming;
in
lib.mkMerge [
  (wg.mkWgQuick {
    interface = "wg-gaming";
    address = [ "${desktop.wg-gaming-ip}/24" ];
    privateKeySecret = "wg-gaming-private";
    listenPort = gamingPort;

    peers = [
      {
        publicKey = lib.strings.trim (
          builtins.readFile ../../../secrets/wireguard-keys/laptop-gaming.pub
        );
        allowedIPs = [ "${laptop.wg-gaming-ip}/32" ];
      }
    ];
  })

  {
    sops.secrets."wg-gaming-private" = {
      sopsFile = ../../../secrets/wireguard-keys/desktop-gaming.key;
      format = "binary";
    };

    networking.firewall = {
      allowedUDPPorts = [ gamingPort ];

      interfaces.wg-gaming.allowedTCPPorts = [
        47984 47989 47990 48010
      ];

      interfaces.wg-gaming.allowedUDPPorts = [
        47998 47999 48000 48002 48010
      ];
    };
  }
]
