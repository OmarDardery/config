# VSCodium extensions pinned by version and hash, so a Nixpkgs update never
# downloads them again. To bump one, change its version, set hash to "" and
# rebuild: the error prints the new hash.
{ pkgs }:
let
  inherit (pkgs) lib stdenv vscode-utils;
in
{
  # Same recipe as Nixpkgs. Unfree, 180 MB, and never in a binary cache.
  claude-code = vscode-utils.buildVscodeMarketplaceExtension {
    mktplcRef = {
      publisher = "anthropic";
      name = "claude-code";
      version = "2.1.331";
      arch = "linux-x64";
      hash = "sha256-Y+qXw4jRf09KWsVyDUCbZvnXR8G7R55eCnhK+M+1+qE=";
    };
    nativeBuildInputs = [ pkgs.autoPatchelfHook ];
    buildInputs = [
      (lib.getLib stdenv.cc.cc)
      pkgs.alsa-lib
    ];
    meta.license = lib.licenses.unfree;
  };

  # Published by Google on Open VSX only. It downloads its own command-line
  # helper on first use.
  antigravity =
    let
      version = "1.14.0";
    in
    vscode-utils.buildVscodeMarketplaceExtension {
      mktplcRef = {
        publisher = "Google";
        name = "google-antigravity";
        inherit version;
      };
      vsix = pkgs.fetchurl {
        name = "google-antigravity-${version}.vsix";
        url = "https://open-vsx.org/api/Google/google-antigravity/${version}/file/Google.google-antigravity-${version}.vsix";
        hash = "sha256-8B2vzI1/zx6PIxeN0N5/F4xbFIXDMczYfgP+ubfqDaE=";
      };
      meta.license = lib.licenses.unfree;
    };
}
