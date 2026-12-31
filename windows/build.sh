#!/bin/bash
# 在 Mac 上生成 dist/TimeAtmosphere-windows-setup.exe。需要 Go 和 NSIS（go、makensis 在 PATH 里），依赖要先用 go mod download 下好
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -n "${GX_ENV:-}" ]; then . "$GX_ENV"; fi   # 可选：先加载一个设置工具路径的脚本
export GOPROXY=off GOTOOLCHAIN=local GOFLAGS=-mod=readonly GOOS=windows GOARCH=amd64 CGO_ENABLED=0
root=$PWD; stage=$(mktemp -d); trap 'rm -rf "$stage"' EXIT
mkdir -p dist
cp -R windows/web "$stage/web"; cp windows/app/app.ico "$stage/"
cd windows/app
go build -trimpath -ldflags "-s -w -H windowsgui" -o "$stage/TimeAtmosphere.exe" .
{ go list -deps -f '{{with .Module}}{{if not .Main}}{{.Path}}|{{.Dir}}{{end}}{{end}}' . | sort -u | while IFS='|' read -r name dir; do
    echo "==== $name"; cat "$dir"/LICENSE*; echo
  done
  echo "==== Go"; cat "$(go env GOROOT)/LICENSE"; } > "$stage/THIRD-PARTY.txt"
LC_ALL=en_US.UTF-8 makensis -V2 -DSTAGE="$stage" -DOUT="$root/dist/TimeAtmosphere-windows-setup.exe" installer.nsi
