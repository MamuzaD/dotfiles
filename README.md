# .dotfiles

config files of all sorts

<details>
  <summary>setup</summary>

- link everything into place

  ```sh
  git clone --recurse-submodules https://github.com/mamuzad/.dotfiles ~/dotfiles
  cd ~/dotfiles
  ./bootstrap.sh -n   # preview
  ./bootstrap.sh
  ```

- skip things on one machine in `bootstrap.local`:

  ```sh
  SKIP=(ghostty wallpaper)
  ```

---

originally inspired by [.dotfiles](https://github.com/theprimeagen/.dotfiles)
</details>
