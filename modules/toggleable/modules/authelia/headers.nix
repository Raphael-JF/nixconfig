{ lib, config, ... }:

let
  protectedDomains = lib.mapAttrsToList
    (_: s: s.auth.domain)
    config.globals.generated.protected-raph-services;
in
{
  options.services.nginx.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule (
      { name, ... }:

      let
        protected = builtins.elem name protectedDomains;
      in
      {
        options.locations = lib.mkOption {
          type = lib.types.attrsOf (lib.types.submodule (
            { name, config, ... }:
            {
              config = lib.mkIf (
                protected
                && name != "= /internal/authelia/authz"
                && config.proxyPass != null
              ) {
                extraConfig = lib.mkAfter ''
                  proxy_set_header Remote-User $auth_user;
                  proxy_set_header Remote-Groups $auth_groups;
                  proxy_set_header Remote-Email $auth_email;
                  proxy_set_header Remote-Name $auth_name;
                '';
              };
            }
          ));
        };
      }
    ));
  };
}
