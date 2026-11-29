# Coordinated Recipiz authentication migration

This draft must be deployed with the Recipiz authelia-proxy-auth branch, not the old local-session backend. Test via a flake input override before merging:

    nixos-rebuild build --flake .#server --override-input recipiz github:Raphael-JF/Recipiz/authelia-proxy-auth

Back up the database before activation. Link old PostgreSQL users to verified LLDAP UUIDs manually (see Recipiz AUTH-MIGRATION.md); do not automatically match usernames. OIDC is disabled by removing its import for now; the file and encrypted secrets remain for Nextcloud.

Public signup accepts only a username and password. The broker creates the LLDAP mail attribute as username@recipiz.invalid (a reserved, non-deliverable domain). No SMTP setup or new SOPS entries are needed. Recovery is manual; keep password reset disabled and do not use synthetic addresses for email-based identity linking. Test LDAP password creation and group membership. The isolated broker uses existing admin and read-only SOPS secrets via systemd credentials; the public app has no access to these files.

The broker assigns only the fixed recipiz group. Its in-memory rate limits reset on restart; add durable rate limits and monitoring before exposing signup at scale.

Check nginx -T and curl: guest frontend, guest GET recipes, guest /api/auth/me and writes (401), wrong group (403), fake Remote-User on public and private routes, actual login/logout, same-origin CSRF checks, and direct backend reachability. The loopback backend trusts local processes; for mutually untrusted services, use an nginx-only Unix socket or additional OS isolation before deployment. Verify the LLDAP and Authelia package versions on the target machine. This draft has not been built or executed.
