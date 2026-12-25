{
  description = "Install QEMU and Wasmtime for cross-platform testing";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-26.11";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };
        buildInputs = [
          pkgs.qemu
          pkgs.wasmtime
        ];

        runShellCmd = (
          cmd:
          let
            script = pkgs.writeShellApplication {
              name = "shell-cmd";
              runtimeInputs = buildInputs;
              text = cmd;
            };
          in
          {
            type = "app";
            program = "${script}/bin/${script.name}";
          }
        );
      in
      {
        devShell = pkgs.mkShell {
          inherit buildInputs;
        };

        apps.test-cross = runShellCmd "zig build test-cross -fqemu -fwasmtime --webui='[::]:12345'";
      }
    );
}
