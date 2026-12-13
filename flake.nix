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
        hyperbole = epkgs.hyperbole.overrideAttrs (old: {
          postInstall =
            (old.postInstall or "")
            + ''
              			for dir in $out/share/emacs/site-lisp/elpa/hyperbole-*; do
                            emacs --batch -l loaddefs-gen \
                              --eval "(loaddefs-generate \"$dir/kotl\" \"$dir/kotl/kotl-autoloads.el\")"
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
          ename = "whisper";
          pname = "whisper.el";
          version = "0.4.9";
          src = pkgs.fetchFromGitHub {
            owner = "sachac";
            repo = "whisper.el";
            rev = "5e6c4886bdff0f483516ff99684e71689216b596";
            hash = "sha256-LUgzdRNZZJ3p9mKVpaV0xuscotTCFEe503pFpj2sfsg=";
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
        aspell = pkgs.aspellWithDicts (dicts: [dicts.la]);
      in ''
        wrapProgram $out/bin/emacs \
        --prefix XDG_DATA_DIRS : ${hunspell}/share \
        --set ASPELL_CONF "dict-dir ${aspell}/lib/aspell" \
        --prefix DICPATH : ${hunspell}/share/hunspell \
        --prefix PATH : ${pkgs.lib.makeBinPath [
          pkgs.jdt-language-server
          pkgs.d2
          pkgs.cmake
          pkgs.gnuplot
          pkgs.sound-theme-freedesktop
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
