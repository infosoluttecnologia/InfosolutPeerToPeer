# Assina NO SRV-APP (a chave não vai para o GitHub) o que o workflow "InfosolutPeerToPeer Windows" gerou.
#   powershell -ExecutionPolicy Bypass -File .\infosolut\assinar.ps1 -Arquivo C:\caminho\InfosolutPeerToPeer-1.5.3-x86_64.msi
#   powershell -ExecutionPolicy Bypass -File .\infosolut\assinar.ps1 -Pasta C:\caminho\InfosolutPeerToPeer-windows-x64-pasta
#
# -Arquivo: assina um MSI ou EXE pronto. -Pasta: assina os .exe/.dll do programa (artefato "pasta"), para o
# caminho em que o MSI é montado depois com os arquivos já assinados (ver INFOSOLUT.md, "Assinatura").
# Usa o certificado de criar-certificado.ps1 (padrão Cert:\LocalMachine\My, no SRV-APP, como administrador) e põe carimbo de tempo: a assinatura
# continua válida depois que o certificado vencer. Usa o signtool (Windows SDK) se houver, com carimbo
# RFC 3161; sem ele, Set-AuthenticodeSignature do próprio Windows.
param(
    [string]$Arquivo,
    [string]$Pasta,
    [string]$Digital,  # impressão digital; vazio = o único certificado Infosolut válido da loja
    [string]$Carimbo = 'http://timestamp.digicert.com',
    [string]$Loja = 'Cert:\LocalMachine\My'
)
$ErrorActionPreference = 'Stop'
$assunto = 'CN=Infosolut Tecnologia, O=Infosolut Tecnologia, C=BR'

if ([bool]$Arquivo -eq [bool]$Pasta) { throw 'Informe -Arquivo OU -Pasta.' }

$certs = @(Get-ChildItem $Loja -CodeSigningCert | Where-Object {
    $_.Subject -eq $assunto -and $_.NotAfter -gt (Get-Date) -and $_.HasPrivateKey -and (-not $Digital -or $_.Thumbprint -eq $Digital) })
if ($certs.Count -ne 1) { throw "Esperava 1 certificado Infosolut com chave neste PC; achei $($certs.Count). Use -Digital ou rode criar-certificado.ps1." }
$cert = $certs[0]

$signtool = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\signtool.exe" -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending | Select-Object -First 1

function Assinar-Um([string]$f) {
    if ($signtool) {
        & $signtool.FullName sign /sha1 $cert.Thumbprint /s My /fd SHA256 /tr $Carimbo /td SHA256 /d 'InfosolutPeerToPeer' $f
        if ($LASTEXITCODE -ne 0) { throw "signtool falhou em $f" }
    } else {
        $r = Set-AuthenticodeSignature -LiteralPath $f -Certificate $cert -HashAlgorithm SHA256 -TimestampServer $Carimbo
        if (-not $r.SignerCertificate) { throw "não assinou $f : $($r.StatusMessage)" }
    }
    $s = Get-AuthenticodeSignature -LiteralPath $f
    # Neste PC o certificado não está em "Autoridades raiz" (só nos clientes, pelo agente): aí o Windows
    # diz UnknownError/NotTrusted. O que importa é a assinatura existir, ser nossa e o arquivo estar íntegro.
    $ok = $s.SignerCertificate.Thumbprint -eq $cert.Thumbprint -and $s.Status -in 'Valid', 'UnknownError', 'NotTrusted'
    if (-not $ok) { throw "conferência falhou em $f : $($s.Status) $($s.StatusMessage)" }
    if (-not $s.TimeStamperCertificate) { Write-Warning "sem carimbo de tempo em $f (servidor $Carimbo fora do ar?)" }
    '{0,-12} {1}' -f $s.Status, $f
}

if ($Arquivo) {
    Assinar-Um (Resolve-Path $Arquivo).Path
    Write-Host "SHA-256 (use no agente): $((Get-FileHash $Arquivo -Algorithm SHA256).Hash.ToLower())"
} else {
    # Drivers de terceiros (monitor virtual) já vêm assinados pelo fabricante: não mexe.
    Get-ChildItem $Pasta -Recurse -File -Include *.exe, *.dll |
        Where-Object { $_.FullName -notmatch 'usbmmidd_v2|RustDeskPrinterDriver' -and (Get-AuthenticodeSignature -LiteralPath $_.FullName).Status -eq 'NotSigned' } |
        ForEach-Object { Assinar-Um $_.FullName }
}
Write-Host "Assinado com $($cert.Subject) ($($cert.Thumbprint))."
