{ config, lib }:

let
  withoutNulls = lib.filterAttrs (_: value: value != null);

  mkWgQuickPeer = peer:
    withoutNulls {
      publicKey = peer.publicKey;
      allowedIPs = peer.allowedIPs;
      endpoint = peer.endpoint or null;
      persistentKeepalive = peer.persistentKeepalive or null;
    };

  mkNetworkManagerPeer = peer: {
    name = "wireguard-peer.${peer.publicKey}";
    value = withoutNulls {
      "allowed-ips" = "${lib.concatStringsSep ";" peer.allowedIPs};";
      endpoint = peer.endpoint or null;
      "persistent-keepalive" = peer.persistentKeepalive or null;
    };
  };

  privateKeyEnvironmentVariable = interface:
    let
      interfaceSuffix = lib.toUpper (
        lib.replaceStrings [ "-" "." ] [ "_" "_" ]
          (lib.removePrefix "wg-" interface)
      );
    in
    "WG_${interfaceSuffix}_PRIVATE";
in
{
  # For persistent/system-managed interfaces (server-side or otherwise).
  mkWgQuick = {
    interface,
    address,
    privateKeySecret,
    peers,
    listenPort ? null,
    autostart ? true,
    dns ? [ ],
  }:
    {
      networking.wg-quick.interfaces.${interface} = {
        inherit address autostart;
        privateKeyFile = config.sops.secrets.${privateKeySecret}.path;
        peers = map mkWgQuickPeer peers;
      }
      // lib.optionalAttrs (listenPort != null) {
        inherit listenPort;
      }
      // lib.optionalAttrs (dns != [ ]) {
        inherit dns;
      };
    };

  # For interfaces managed interactively by NetworkManager (for example via GNOME).
  mkNetworkManager = {
    interface,
    privateKeySecret,
    peers,
    ipv4,
    ipv6,
    listenPort ? null,
    autoconnect ? false,
    wireguardOptions ? { },
  }:
    let
      privateKeyVariable = privateKeyEnvironmentVariable interface;
      templateName = "wireguard-${interface}.env";

      peerSettings = builtins.listToAttrs (map mkNetworkManagerPeer peers);

      wireguard =
        wireguardOptions
        // {
          private-key = builtins.concatStringsSep "" [ "$" privateKeyVariable ];
          private-key-flags = 0;
        }
        // lib.optionalAttrs (listenPort != null) {
          "listen-port" = listenPort;
        };
    in
    {
      # The private key itself stays in the SOPS secret; only its runtime
      # placeholder is rendered into this environment file.
      sops.templates.${templateName} = {
        content = ''
          ${privateKeyVariable}=${config.sops.placeholder.${privateKeySecret}}
        '';
        mode = "0400";
      };

      networking.networkmanager.ensureProfiles = {
        environmentFiles = [
          config.sops.templates.${templateName}.path
        ];

        profiles.${interface} = {
          connection = {
            id = interface;
            type = "wireguard";
            interface-name = interface;
            inherit autoconnect;
          };

          inherit wireguard ipv4 ipv6;
        } // peerSettings;
      };
    };
}
