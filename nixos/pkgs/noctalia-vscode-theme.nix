# A VSCodium theme whose colors are the file Noctalia renders from the palette.
{ pkgs, themeFile }:
let
  manifest = {
    name = "noctalia-theme";
    displayName = "Noctalia";
    publisher = "local";
    version = "1.0.0";
    engines.vscode = "^1.80.0";
    categories = [ "Themes" ];
    contributes.themes = [
      {
        id = "Noctalia";
        label = "Noctalia";
        uiTheme = "vs-dark";
        path = "./themes/noctalia.json";
      }
    ];
  };
  id = "${manifest.publisher}.${manifest.name}";
in
pkgs.runCommand "vscode-extension-noctalia-theme"
  {
    inherit (manifest) version;
    manifest = builtins.toJSON manifest;
    passAsFile = [ "manifest" ];
    passthru = {
      vscodeExtUniqueId = id;
      vscodeExtPublisher = manifest.publisher;
      vscodeExtName = manifest.name;
    };
  }
  ''
    dir=$out/share/vscode/extensions/${id}
    mkdir -p $dir/themes
    cp $manifestPath $dir/package.json
    ln -s ${themeFile} $dir/themes/noctalia.json
  ''
