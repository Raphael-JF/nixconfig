{ pkgs, config, lib,   ... }:
let 
  port = config.globals.ports.healthchecks;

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
  lib.listToAttrs (map (name:
    lib.nameValuePair "healthchecks-uuid-${name}" {
      owner = "healthchecks";
      group = "healthchecks";
      mode = "0400";
    }
  ) config.globals.generated.checked-raph-services);


  systemd.services = lib.genAttrs config.globals.generated.checked-raph-services (name: {
    serviceConfig = {
      ExecStartPre = lib.mkBefore [
        "-+${pkgs.util-linux}/bin/runuser -u healthchecks -- ${pingScript} ${name} start"
      ];

      ExecStopPost = lib.mkAfter [
        "-+${pkgs.util-linux}/bin/runuser -u healthchecks -- ${pingScript} ${name} \${SERVICE_RESULT}"
      ];
    };
  });

  services.healthchecks = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = port;
    settings = {
      SITE_ROOT = "http://127.0.0.1:${toString port}";
      ALLOWED_HOSTS = [ "127.0.0.1" ];
      SECRET_KEY_FILE = config.sops.secrets."healthchecks-secret-key".path;
    };
  };
}
