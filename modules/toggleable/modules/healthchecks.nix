{ pkgs, config, lib,   ... }:
let 
  port = config.globals.ports.healthchecks;

  pingScript = pkgs.writeShellScript "healthchecks-ping" ''
    set -eu

    service="$1"
    status="$2"

    uuid=$(cat "/run/secrets/healthchecks-uuid-$service")
    url="http://127.0.0.1:${port}/ping/$uuid"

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

  checkedServices = lib.filterAttrs
    (_: service: service.checkhealth)
    config.globals.raph-services;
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
    lib.nameValuePair "healthchecks-uuid-${name}" { # name is the service name (see config.globals.raph-services)
      owner = "checkhealth";
      group = "checkhealth";
      mode = "0400";
    }
  ) checkedServices;


  systemd.services = lib.mapAttrs (name: _: {
    serviceConfig = {
      ExecStartPre = lib.mkBefore [
        "-+${pkgs.util-linux}/bin/runuser -u checkhealth -- ${pingScript} ${name} start"
      ];

      ExecStopPost = lib.mkAfter [
        "-+${pkgs.util-linux}/bin/runuser -u checkhealth -- ${pingScript} ${name} \${SERVICE_RESULT}"
      ];
    };
  }) checkedServices;

  raph-services.icloud-backup-raph.healthchecks = {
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
