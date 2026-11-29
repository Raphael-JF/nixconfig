{ inputs, config, lib, ... }:
let
  domain = config.services.recipiz.frontendUrl;
  backend = "http://127.0.0.1:${toString config.services.recipiz.backendPort}";
  auth = import ./authelia/protect.nix { inherit config; };
  identity = ''
    proxy_set_header Remote-User $auth_user;
    proxy_set_header Remote-Groups $auth_groups;
    proxy_set_header Remote-Email "";
    proxy_set_header Remote-Name "";
    proxy_set_header Cookie "";
    proxy_set_header X-Forwarded-For $remote_addr;
  '';
  publicReads = [
    "^/api/recipes([?].*)?$"
    "^/api/recipes/[0-9]+([?].*)?$"
    "^/api/matchingRecipes([?].*)?$"
    "^/api/matchingIngredients([?].*)?$"
    "^/api/matchingTags([?].*)?$"
    "^/api/auth/logout$"
  ];
in
{
  imports = [
    inputs.recipiz.nixosModules.default
    ./postgresql.nix
    ./recipiz-account-broker.nix
  ];
  config = {
    services.recipiz = {
      enable = true;
      packageDirectory = "/var/lib/recipiz";
      backendPort = config.globals.ports.recipiz-backend;
      frontendUrl = "recipiz.${config.globals.server-url}";
    };

    # Explicit rules for this public application, before the generic admins rule.
    services.authelia.instances.main.settings.access_control.rules = lib.mkBefore [
      {
        inherit domain;
        resources = publicReads;
        methods = [ "GET" "HEAD" ];
        policy = "bypass";
      }
      {
        inherit domain;
        resources = [ "^/api/auth/register$" ];
        methods = [ "POST" ];
        policy = "bypass";
      }
      {
        inherit domain;
        subject = [ "group:admins" ];
        policy = "two_factor";
      }
      {
        inherit domain;
        subject = [ "group:recipiz" ];
        policy = "one_factor";
      }
      {
        inherit domain;
        policy = "deny";
      }
    ];

    services.nginx.virtualHosts.${domain} = {
      # Static frontend remains public. Only API locations run auth_request.
      extraConfig = ''
        auth_request_set $auth_user $upstream_http_remote_user;
        auth_request_set $auth_groups $upstream_http_remote_groups;
        auth_request_set $auth_redirect $upstream_http_location;
      '';
      locations = auth.locations // {
        "/api/" = {
          recommendedProxySettings = false;
          extraConfig = ''
            auth_request /internal/authelia/authz;
            ${identity}
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_cache off;
            add_header Cache-Control "no-store" always;
          '';
        };
        "= /api/auth/login" = {
          proxyPass = "${backend}/auth/login";
          recommendedProxySettings = false;
          extraConfig = ''
            auth_request /internal/authelia/authz;
            error_page 401 =302 $auth_redirect;
            ${identity}
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_cache off;
            add_header Cache-Control "no-store" always;
          '';
        };
      };
    };

    systemd.services.recipiz-backend.environment = {
      RECIPIZ_AUTH_PORTAL = "https://auth.${config.globals.server-url}";
      RECIPIZ_REGISTRATION_SOCKET = "/run/recipiz-account-broker/broker.sock";
    };
  };
}
