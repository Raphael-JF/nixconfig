{ config, lib }:

let
  withoutNulls = lib.filterAttrs (_: value: value != null);

  mkWgQuickPeer = peer:
    withoutNulls ({
      publicKey = peer.publicKey;
      allowedIPs = peer.allowedIPs;
      endpoint = peer.endpoint or null;
      persistentKeepalive = peer.persistentKeepalive or null;
    } // lib.optionalAttrs (peer ? presharedKeySecret) {
      presharedKeyFile = config.sops.secrets.${peer.presharedKeySecret}.path;
    });

  privateKeyEnvironmentVariable = interface:
    let
      interfaceSuffix = lib.toUpper (
        lib.replaceStrings [ "-" "." ] [ "_" "_" ]
          (lib.removePrefix "wg-" interface)
      );
    in
    "WG_${interfaceSuffix}_PRIVATE";

  peerPresharedKeyEnvironmentVariable = interface: index:
    let
      interfaceSuffix = lib.toUpper (
        lib.replaceStrings [ "-" "." ] [ "_" "_" ]
          (lib.removePrefix "wg-" interface)
      );
    in
    "WG_${interfaceSuffix}_PEER_${toString index}_PRESHARED_KEY";

  mkNetworkManagerPeer = interface: index: peer:
    let
      pskVariable = peerPresharedKeyEnvironmentVariable interface index;
    in
    {
      name = "wireguard-peer.${peer.publicKey}";
      value = withoutNulls ({
        "allowed-ips" = "${lib.concatStringsSep ";" peer.allowedIPs};";
        endpoint = peer.endpoint or null;
        "persistent-keepalive" = peer.persistentKeepalive or null;
      } // lib.optionalAttrs (peer ? presharedKeySecret) {
        "preshared-key" = "$" + pskVariable;
        "preshared-key-flags" = 0;
      });
    };

  indexedPeers = peers: lib.imap0 (index: peer: { inherit index peer; }) peers;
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
    table ? null,
    preUp ? null,
    postUp ? null,
    preDown ? null,
    postDown ? null,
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
      }
      // lib.optionalAttrs (table != null) {
        inherit table;
      }
      // lib.optionalAttrs (preUp != null) {
        inherit preUp;
      }
      // lib.optionalAttrs (postUp != null) {
        inherit postUp;
      }
      // lib.optionalAttrs (preDown != null) {
        inherit preDown;
      }
      // lib.optionalAttrs (postDown != null) {
        inherit postDown;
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

      indexed = indexedPeers peers;
      peerSettings = builtins.listToAttrs (
        map (entry: mkNetworkManagerPeer interface entry.index entry.peer) indexed
      );

      privateKeyLine = "${privateKeyVariable}=${config.sops.placeholder.${privateKeySecret}}";

      presharedKeyLines = map
        (entry:
          let
            peer = entry.peer;
            variable = peerPresharedKeyEnvironmentVariable interface entry.index;
          in
          "${variable}=${config.sops.placeholder.${peer.presharedKeySecret}}"
        )
        (builtins.filter (entry: entry.peer ? presharedKeySecret) indexed);

      wireguard =
        wireguardOptions
        // {
          private-key = "$" + privateKeyVariable;
          private-key-flags = 0;
        }
        // lib.optionalAttrs (listenPort != null) {
          "listen-port" = listenPort;
        };
    in
    {
      # Private and preshared keys stay in SOPS; the template only exposes
      # their runtime placeholders to NetworkManager's environment.
      sops.templates.${templateName} = {
        content = lib.concatStringsSep "\n" ([ privateKeyLine ] ++ presharedKeyLines) + "\n";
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
