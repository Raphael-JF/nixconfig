{ config, pkgs, ... }:

let
  domain = config.globals.server-url;
  emptyRoot = pkgs.runCommand "authelia-welcome-empty" {} "mkdir -p $out";
in
{
  services.nginx.virtualHosts.${domain}.locations = {
    "= /welcome" = {
      root = "${emptyRoot}";
      # try_files executes after the access phase (unlike return/rewrite).
      # Only a successful Authelia authorization reaches the named location.
      tryFiles = "/not-present @authelia_welcome_homepage";
      extraConfig = ''
        auth_request /internal/authelia/authz;
        error_page 401 =302 $auth_redirect;
        error_page 403 =302 https://auth.${domain}/authenticated;
        add_header Cache-Control "no-store" always;
      '';
    };

    "@authelia_welcome_homepage" = {
      return = "302 https://${domain}/";
      extraConfig = ''
        auth_request off;
        add_header Cache-Control "no-store" always;
      '';
    };
  };
}
