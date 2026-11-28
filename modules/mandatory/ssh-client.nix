{ hostname, config, ... }:
{
  sops.secrets.ssh-client-key = {
      sopsFile = ../../secrets/ssh-keys-client.yaml;
      key = hostname;
      mode = "0600";
      owner = "raph";
      group = "users";
      path = "/home/raph/.ssh/${hostname}";
  };
  programs.ssh  = {
    extraConfig = ''
      Host *
        IdentityFile "~/.ssh/${hostname}"
        IdentitiesOnly yes

      Host enseirb
        HostName ssh.enseirb-matmeca.fr
        User rjontef

      Host almapedago travail64 deepeirb 24p107-05
        User rjontef
        ProxyJump enseirb
        SetEnv TERM=xterm-256color

      Host thor 
        HostName thor.enseirb-matmeca.fr

      Host gh github.com
        HostName github.com
        User git

      Host server 
        HostName ${config.globals.server-url} 
        User raph

      Host laptop
        HostName 192.168.1.38
        User raph
        ProxyJump server

      Host desktop
        HostName 192.168.1.104
        User raph
        ProxyJump server
    '';
  };
}
