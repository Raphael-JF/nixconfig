{ lib, config, ... }:

let
 protectedDomains = lib.mapAttrsToList
  (_: s: s.auth.domain)
  (lib.filterAttrs
    (_: s: s.auth.upstream == null)
    config.globals.generated.protected-raph-services);

  identityHeaders = ''
    proxy_set_header Remote-User $auth_user;
    proxy_set_header Remote-Groups $auth_groups;
    proxy_set_header Remote-Email $auth_email;
    proxy_set_header Remote-Name $auth_name;
  '';
in
{
  options.services.nginx.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule (
      { name, ... }:
      let
        protected = builtins.elem name protectedDomains;
      in
      {
        config.extraConfig =
          lib.mkIf protected identityHeaders;

        options.locations = lib.mkOption {
          type = lib.types.attrsOf (lib.types.submodule (
            { name, ... }: {
              config.extraConfig = lib.mkIf (
                protected
                && name != "= /internal/authelia/authz"
              ) identityHeaders;
            }
          ));
        };
      }
    ));
  };
}
