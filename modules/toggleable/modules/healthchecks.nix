{ pkgs, config, lib,   ... }:
let 
  port = config.globals.ports.healthchecks;

  checked = config.globals.generated.checked-raph-services;

  pingScript = pkgs.writeShellScript "healthchecks-ping" ''
    set -eu

    service="$1"
    status="$2"

    uuid=$(cat "/run/secrets/healthchecks-uuid-$service")
    url="http://127.0.0.1:${toString port}/ping/$uuid"

    case "$status" in
      start)
        url="$url/start"
        ;;
      success)
        ;;
      *)
        url="$url/fail"
        ;;
    esac

    ${pkgs.curl}/bin/curl \
      --fail \
      --silent \
      --show-error \
      --max-time 5 \
      --retry 2 \
      --retry-max-time 10 \
      "$url" > /dev/null
  '';
in 
{

  sops.secrets =
  {
    "healthchecks-secret-key" = {
        restartUnits = [ "healthchecks.service" ];
        key = "healthchecks-secret-key";
        owner = "healthchecks";
        group = "healthchecks";
    };

    "healthchecks-api-key" = {};
  } //
  lib.mapAttrs' (name: _:
    lib.nameValuePair "healthchecks-uuid-${name}" {
      owner = "healthchecks";
      group = "healthchecks";
      mode = "0400";
    }
  ) checked;


  systemd.services = lib.mkMerge (lib.mapAttrsToList (name: s:
    let unit = if s.aliases.systemdUnit == null then name else lib.removeSuffix ".service" s.aliases.systemdUnit;
    in {
      ${unit}.serviceConfig = {
        ExecStartPre = lib.mkBefore [
          "-+${pkgs.util-linux}/bin/runuser -u healthchecks -- ${pingScript} ${name} start"
        ];

        ExecStopPost = lib.mkAfter [
          "-+${pkgs.util-linux}/bin/runuser -u healthchecks -- ${pingScript} ${name} \${SERVICE_RESULT}"
        ];
      };
    }
  ) checked);

  services.healthchecks = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = port;
    settings = {
      SITE_ROOT = "https://${config.globals.raph-services.healthchecks.auth.domain}";
      ALLOWED_HOSTS = [ "*" ];
      REMOTE_USER_HEADER = "HTTP_X_AUTHENTIK_EMAIL";
      SECRET_KEY_FILE = config.sops.secrets."healthchecks-secret-key".path;
    };
  };
}
