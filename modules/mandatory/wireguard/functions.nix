{ config, lib }:

let
  withoutNulls = lib.filterAttrs (_: value: value != null);

  mkWgQuickPeer = peer:
    withoutNulls ({
      publicKey = peer.publicKey;
      allowedIPs = peer.allowedIPs;
      endpoint = peer.endpoint or null;
      persistentKeepalive = peer.persistentKeepalive or null;
    });

  privateKeyEnvironmentVariable = interface:
    let
      interfaceSuffix = lib.toUpper (
        lib.replaceStrings [ "-" "." ] [ "_" "_" ]
          (lib.removePrefix "wg-" interface)
      );
    in
    "WG_${interfaceSuffix}_PRIVATE";


  mkNetworkManagerPeer = peer: {
    name = "wireguard-peer.${peer.publicKey}";
    value = withoutNulls {
      "allowed-ips" = "${lib.concatStringsSep ";" peer.allowedIPs};";
      endpoint = peer.endpoint or null;
      "persistent-keepalive" = peer.persistentKeepalive or null;
    };
  };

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
  }:
    let
      privateKeyVariable = privateKeyEnvironmentVariable interface;
      templateName = "wireguard-${interface}.env";

      peerSettings = builtins.listToAttrs (
        map mkNetworkManagerPeer peers
      );
      privateKeyLine = "${privateKeyVariable}=${config.sops.placeholder.${privateKeySecret}}";

      wireguard =
        {
          private-key = "$" + privateKeyVariable;
          private-key-flags = 0;
        }
        // lib.optionalAttrs (listenPort != null) {
          "listen-port" = listenPort;
        };
    in
    {
      # Private keys stay in SOPS; the template only exposes
      # their runtime placeholders to NetworkManager's environment.
      sops.templates.${templateName} = {
        content = privateKeyLine + "\n";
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
            autoconnect = false;
          };

          inherit wireguard ipv4 ipv6;
        } // peerSettings;
      };
    };

  pub = name : lib.strings.trim ( builtins.readFile name );
}
