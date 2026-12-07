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
        (epkgs.melpaBuild {
          pname = "whisper.el";
          ename = "whisper";
          version = "0.4.9";
          src = pkgs.fetchFromGitHub {
            owner = "natrys";
            repo = "whisper.el";
            rev = "dfec03903fe57a99e9e1df3bb0d67395e7a53b8d";
            hash = "sha256-EGfw0MbyzMn1LR7CV9ltUZs7YmqFu3AiPg8LynWbkbQ=";
          };
          recipe = pkgs.writeText "recipe" ''
            (whisper :repo "natrys/whisper.el" :fetcher github)
          '';
        })

        pkgs.graphviz
        pkgs.tinymist
        ];
    };
  in {
    packages.${system}.default = pkgs.symlinkJoin {
      name = "emacs";
      paths = [myEmacs];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = let
        hunspell = pkgs.hunspell.withDicts (dicts: with dicts; [de_DE en_GB-ise]);
      in ''
        wrapProgram $out/bin/emacs \
        --prefix XDG_DATA_DIRS : ${hunspell}/share \
        --prefix DICPATH : ${hunspell}/share/hunspell \
        --prefix PATH : ${pkgs.lib.makeBinPath [
          pkgs.jdt-language-server
          pkgs.d2
          pkgs.cmake
          pkgs.gnuplot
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
                setspace
                babel
                babel-german
                geometry

				latexmk				
                pgfplots
                pdfpages
				pdflscape
              ]
          ))
        ]}
      '';
    };
  };
}
