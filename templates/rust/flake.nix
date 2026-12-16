{
  description = "Rust development shell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = {
    self,
    nixpkgs,
    rust-overlay,
  }: let
    systems = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
    forAllSystems = f:
      nixpkgs.lib.genAttrs systems (system:
        f (import nixpkgs {
          inherit system;
          overlays = [rust-overlay.overlays.default];
        }));
  in {
    devShells = forAllSystems (pkgs: let
      # Toolchain (channel, components, targets) is defined in
      # rust-toolchain.toml, so rustup and CI outside Nix agree with this shell.
      toolchain = pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;
    in {
      default = pkgs.mkShell {
        packages = with pkgs; [
          toolchain
          pkg-config
          # Native dependencies of your crates go here, e.g.:
          # openssl
          # protobuf
        ];

        # Lets rust-analyzer find the standard library sources.
        RUST_SRC_PATH = "${toolchain}/lib/rustlib/src/rust/library";

        shellHook = ''
          # Keep cargo's cache and installed binaries per project, not in ~/.cargo.
          export CARGO_HOME="$PWD/.cargo-home"
          echo "$(rustc --version)"
        '';
      };
    });

    formatter = forAllSystems (pkgs: pkgs.alejandra);
  };
}
