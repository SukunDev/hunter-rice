#!/usr/bin/env bash
# Build rise-sunbreak.vsix without vsce (a vsix is a zip with two manifests), then: code --install-extension rise-sunbreak.vsix
set -euo pipefail
cd "$(dirname "$0")"
v=$(python3 -c 'import json;print(json.load(open("package.json"))["version"])')
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/extension/themes"; cp package.json "$t/extension/"; cp themes/*.json "$t/extension/themes/"
cat > "$t/[Content_Types].xml" <<'X'
<?xml version="1.0" encoding="utf-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension=".json" ContentType="application/json"/><Default Extension=".vsixmanifest" ContentType="text/xml"/></Types>
X
cat > "$t/extension.vsixmanifest" <<X
<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011">
  <Metadata>
    <Identity Language="en-US" Id="rise-sunbreak" Version="$v" Publisher="rise"/>
    <DisplayName>RISE · Sunbreak</DisplayName>
    <Description xml:space="preserve">Elgado Night — a Monster Hunter Rise: Sunbreak inspired dark theme.</Description>
    <Categories>Themes</Categories>
    <Properties><Property Id="Microsoft.VisualStudio.Code.Engine" Value="^1.70.0"/></Properties>
  </Metadata>
  <Installation><InstallationTarget Id="Microsoft.VisualStudio.Code"/></Installation>
  <Dependencies/>
  <Assets><Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/></Assets>
</PackageManifest>
X
rm -f rise-sunbreak.vsix
# zip without needing the zip binary
python3 -I - "$t" "$(pwd)/rise-sunbreak.vsix" <<'P'
import os, sys, zipfile
src, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk(src):
        for f in files:
            full = os.path.join(root, f)
            z.write(full, os.path.relpath(full, src))
P
echo "built $(pwd)/rise-sunbreak.vsix"
