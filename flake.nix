{
  description = "Bernays CLI installer";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs = inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];

      perSystem = { pkgs, ... }: {
        
        packages.default = pkgs.stdenvNoCC.mkDerivation {
          name = "bernays-installer";
          src = ./.;
          dontPatchShebangs = true;

          nativeBuildInputs = [ pkgs.shellcheck ];

          buildPhase = ''
            echo "Verifying Templater Script Syntax..."
            shellcheck templater.sh

            echo "Creating Installer..."
            sed '/<<.*__BERNAYS_SCRIPT__/r templater.sh' nix-installer.sh > installer.sh

            echo "Verifying Installer Script Syntax..."
            shellcheck installer.sh
          '';

          doCheck = true;
          checkPhase = ''
            HOME="$TMPDIR/home" PATH="$TMPDIR/home/.local/bin:$PATH" sh installer.sh
            test -x "$TMPDIR/home/.local/bin/bernays"
            cmp templater.sh "$TMPDIR/home/.local/bin/bernays"
          '';

          installPhase = ''
            mkdir -p $out
            cp installer.sh $out/installer.sh
            chmod +x $out/installer.sh
          '';
        };
      };
    };
}
