$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$temp = Join-Path ([IO.Path]::GetTempPath()) ('osmi-proto-verify-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
if ((protoc --version) -ne 'libprotoc 32.1') { throw 'Expected protoc 32.1' }
if ((protoc-gen-go --version) -notmatch 'v1.36.11$') { throw 'Expected protoc-gen-go 1.36.11' }
if ((protoc-gen-go-grpc --version) -notmatch '1.6.2$') { throw 'Expected protoc-gen-go-grpc 1.6.2' }
if ((protoc-gen-grpc-gateway --version) -notmatch 'v2.28.0') { throw 'Expected grpc-gateway 2.28.0' }
& protoc "-I$root/proto" "-I$root/third_party" "--go_out=$temp" --go_opt=paths=source_relative "--go-grpc_out=$temp" --go-grpc_opt=paths=source_relative "--grpc-gateway_out=$temp" --grpc-gateway_opt=paths=source_relative "$root/proto/osmi.proto"
if ($LASTEXITCODE -ne 0) { throw 'Generation failed; existing files were not changed' }
foreach ($file in @('osmi.pb.go','osmi_grpc.pb.go','osmi.pb.gw.go')) {
    $expected = [IO.File]::ReadAllText((Join-Path $root "gen/pb/$file")).Replace("`r`n", "`n")
    $actual = [IO.File]::ReadAllText((Join-Path $temp $file)).Replace("`r`n", "`n")
    if ($expected -cne $actual) { throw "Generated contract differs: $file; output preserved in $temp" }
}
Write-Output 'PROTO_GENERATION_REPRODUCIBLE=PASS|FILES=3'
