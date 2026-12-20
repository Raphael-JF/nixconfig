{pkgs, lib, config, ...}:


let
  # proxyApps = [
  #   { slug = "whoami"; name = "Whoami"; upstream = "http://127.0.0.1:8080"; }
    # { slug = "autre"; name = "Autre"; upstream = "http://127.0.0.1:9000"; }
  # ];
  proxyApps = lib.mapAttrsToList
  (name: value: value // {
    name = name;
    slug = slugify name;
    allowedGroups = value.auth.allowedGroups;
    upstream = value.auth.upstream;
    domain = value.auth.domain;
  })
  config.globals.generated.proxy-protected-raph-services;

  slugify = name:
    let
      lower = lib.toLower name;
      chars = lib.stringToCharacters lower;
      normalized = map
        (c: if builtins.match "[a-z0-9]" c != null then c else "-")
        chars;
    in
      lib.concatStringsSep "" normalized;


  mkBinding = app: pkgs.lib.concatStrings (pkgs.lib.imap0 (i: group:
    "\n" + builtins.concatStringsSep "\n" [
      "  - model: authentik_policies.policybinding"
      "    identifiers:"
      "      target: !KeyOf application"
      "      order: ${toString i}"
      "    attrs:"
      "      group: !Find [authentik_core.group, [name, ${group}]]"
      "      enabled: true"
      "      negate: false"
      "      timeout: 30"
    ]) (app.allowedGroups or [ ]));

  mkAppBlueprint = app: pkgs.writeText "app-${app.slug}.yaml" ''
    version: 1
    metadata:
      name: app-${app.slug}
    entries:
      - model: authentik_providers_proxy.proxyprovider
        id: provider
        identifiers:
          name: ${app.slug}
        attrs:
          authorization_flow: !Find [authentik_flows.flow, [slug, default-provider-authorization-implicit-consent]]
          # Log out the Authentik session as well as the current application,
          # triggering single logout for the other connected applications.
          invalidation_flow: !Find [authentik_flows.flow, [slug, default-invalidation-flow]]
          external_host: https://${app.domain}
          internal_host: ${app.upstream}

      - model: authentik_core.application
        id: application
        identifiers:
          slug: ${app.slug}
        attrs:
          name: ${app.name}
          provider: !KeyOf provider${mkBinding app}
  '';
  # Le seul fichier "transversal" : la liste des providers de l'outpost
  outpostBlueprint = pkgs.writeText "outpost.yaml" ''
    version: 1
    metadata:
      name: embedded-outpost
    entries:
      - model: authentik_outposts.outpost
        identifiers:
          name: authentik Embedded Outpost
        attrs:
          providers:
    ${pkgs.lib.concatMapStringsSep "\n" (a:
      "        - !Find [authentik_providers_proxy.proxyprovider, [name, ${a.slug}]]") proxyApps}
  '';
in
  pkgs.runCommand "authentik-blueprints"
    { exportReferencesGraph = [ "graph" pkgs.authentik ]; } ''
    src=$(grep -E '^/nix/store/[a-z0-9]{32}-python3[.0-9]*-authentik-[0-9.]+$' graph | head -n1)
    test -d "$src/blueprints" || { echo "blueprints introuvables"; exit 1; }
    mkdir -p $out
    cp -r "$src/blueprints/." $out/
    chmod -R u+w $out
    mkdir -p $out/custom
    cp ${outpostBlueprint} $out/custom/outpost.yaml
    ${pkgs.lib.concatMapStringsSep "\n" (a:
      "cp ${mkAppBlueprint a} $out/custom/app-${a.slug}.yaml") proxyApps}
  ''
