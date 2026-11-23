# In your Home Manager configuration (e.g., users/fentas/home.nix or a relevant module)
{...}: {
  xdg.configFile."fcitx5/".source = ./dotfiles/fcitx5;
}
