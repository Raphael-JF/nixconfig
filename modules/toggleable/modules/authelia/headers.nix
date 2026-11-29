{ config }:

let
  port = config.globals.ports.authelia;
in
{
  extraConfig = ''
    auth_request /internal/authelia/authz;

    auth_request_set $auth_user $upstream_http_remote_user;
    auth_request_set $auth_groups $upstream_http_remote_groups;
    auth_request_set $auth_email $upstream_http_remote_email;
    auth_request_set $auth_name $upstream_http_remote_name;

    auth_request_set $auth_redirect $upstream_http_location;
    error_page 401 =302 $auth_redirect;
  '';

  locations."= /internal/authelia/authz" = {
    proxyPass =
      "http://127.0.0.1:${toString port}/api/authz/auth-request";

    recommendedProxySettings = false;

    extraConfig = ''
      internal;
      auth_request off;

      proxy_pass_request_body off;
      proxy_set_header Content-Length "";
      proxy_set_header Connection "";

      proxy_set_header X-Original-Method $request_method;
      proxy_set_header X-Original-URL $scheme://$http_host$request_uri;
      proxy_set_header X-Forwarded-For $remote_addr;

      proxy_http_version 1.1;
      proxy_cache off;
      proxy_intercept_errors off;
    '';
  };
}
