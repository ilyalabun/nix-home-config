{ config, pkgs, lib, ... }:
{
  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = "ilabun";
  home.homeDirectory = "/home/ilabun";

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "25.11"; # Please read the comment before changing.

  # Whitelist unfree packages (for claude-code, etc)
  # nixpkgs.config.allowUnfree = true;
  nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [
    "claude-code"
    "vscode"
    "code"
  ];

  programs.vscode = {
    enable = true;
    profiles.default.extensions = with pkgs.vscode-extensions; [
      dracula-theme.theme-dracula
      vscodevim.vim
      eamodio.gitlens
      ms-python.python
      golang.go
      rust-lang.rust-analyzer
      davidanson.vscode-markdownlint
      yzhang.markdown-all-in-one
    ];
  };

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = [
    pkgs.neovim
    pkgs.tmux
    pkgs.claude-code

    # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })

    (pkgs.writeShellScriptBin "update-home" ''
      nix-shell '<home-manager>' -A install
    '')

    # VSCode's chrome-sandbox must be owned by root with SUID bit (mode 4755).
    # The Nix store is never root-owned, so we fix it after each switch.
    # Run setup-vscode-sandbox once to grant passwordless sudo for the fix.
    (pkgs.writeShellScriptBin "setup-vscode-sandbox" ''
      sudo tee /etc/sudoers.d/vscode-sandbox > /dev/null <<EOF
      ${config.home.username} ALL=(root) NOPASSWD: /usr/bin/chown root\:root /nix/store/*/lib/vscode/chrome-sandbox
      ${config.home.username} ALL=(root) NOPASSWD: /usr/bin/chmod 4755 /nix/store/*/lib/vscode/chrome-sandbox
      EOF
      sudo chmod 440 /etc/sudoers.d/vscode-sandbox
      echo "Done. Run home-manager switch to apply the sandbox fix."
    '')

    (pkgs.writeShellScriptBin "fix-vscode-sandbox" ''
      /usr/bin/sudo /usr/bin/chown root:root ${pkgs.vscode}/lib/vscode/chrome-sandbox
      /usr/bin/sudo /usr/bin/chmod 4755 ${pkgs.vscode}/lib/vscode/chrome-sandbox
    '')
  ];

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    ".config/nvim" = {
      source=dotfiles/nvim;
      recursive=true;
    };

    ".tmux.conf" = {
      source=dotfiles/.tmux.conf;
    };

    ".ssh/config" = {
      source=dotfiles/ssh_config;
    };
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/ilabun/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    # EDITOR = "emacs";
  };

  # VSCode's chrome-sandbox must be owned by root with SUID bit (mode 4755).
  # The Nix store is never root-owned, so we fix it after each switch.
  # Requires passwordless sudo for these two commands, e.g. via /etc/sudoers.d/.
  home.activation.fixVscodeSandbox = lib.hm.dag.entryAfter ["writeBoundary"] ''
    $DRY_RUN_CMD /usr/bin/sudo /usr/bin/chown root:root "${pkgs.vscode}/lib/vscode/chrome-sandbox"
    $DRY_RUN_CMD /usr/bin/sudo /usr/bin/chmod 4755 "${pkgs.vscode}/lib/vscode/chrome-sandbox"
  '';

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
