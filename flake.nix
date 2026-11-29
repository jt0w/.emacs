{
  description = "Emacs configuration with emacs-overlay";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    emacs-overlay.url = "github:nix-community/emacs-overlay";
  };

  outputs = {
    nixpkgs,
    emacs-overlay,
    ...
  }: let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      overlays = [emacs-overlay.overlays.default];
    };

    myEmacs = pkgs.emacsWithPackagesFromUsePackage {
      package = pkgs.emacs-pgtk;
      config = ./Config.org;
      defaultInitFile = true;
      alwaysEnsure = true;
      alwaysTangle = true;

      override = epkgs: {
        org = epkgs.elpaDevelPackages.org;
        org-noter = epkgs.org-noter.overrideAttrs (old: {
          postPatch =
            (old.postPatch or "")
            + ''
              for f in $(find . -name org-noter-org-roam.el); do
                sed -i "0,/^(require/s//(require 'org-macs)\n(require/" "$f"
              done
            '';
        });
      };

      extraEmacsPackages = epkgs: [
        epkgs.treesit-grammars.with-all-grammars
        epkgs.use-package
        epkgs.general
        epkgs.elpaDevelPackages.org

        pkgs.graphviz
        pkgs.tinymist
        # pkgs.hunspellDicts.de_DE
        # pkgs.hunspellDicts.en_GB-ise
		];
    };
  in {
    packages.${system}.default = pkgs.symlinkJoin {
      name = "emacs";
      paths = [myEmacs];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = let
        hunspell = pkgs.hunspell.withDicts (with pkgs.hunspellDicts; [de_DE en_GB-ise]);
      in ''
            wrapProgram $out/bin/emacs \
            --prefix XDG_DATA_DIRS : ${hunspell}/share \
            --prefix DICPATH : ${hunspell}/share/hunspell \
            --prefix PATH : ${pkgs.lib.makeBinPath [
          pkgs.jdt-language-server
          pkgs.d2
          (pkgs.texliveBasic.withPackages (
            ps:
              with ps; [
                # needed for previews and such
                dvisvgm
                preview
                mylatexformat
                wrapfig
                amsmath
                ulem
                hyperref
                capt-of
                cm-super

                pgfplots
              ]
          ))
        ]}
      '';
    };
  };
}
