# Cria, UMA vez, o certificado de assinatura de código da Infosolut neste PC (autoassinado).
# Rode no PowerShell do próprio usuário (não precisa de administrador):
#   powershell -ExecutionPolicy Bypass -File .\infosolut\criar-certificado.ps1
#
# - A chave privada fica só na loja Cert:\CurrentUser\My deste PC e NÃO pode ser exportada.
# - Nenhum .pfx nem senha é gravado. Sai só o certificado PÚBLICO (infosolut\infosolut-codesign.cer),
#   que vai embutido no agente para os computadores confiarem nos programas assinados por ele.
# - Serve só para assinar código (EKU 1.3.6.1.5.5.7.3.3); não é autoridade certificadora (CA=false),
#   então não emite outros certificados nem serve para sites.
$ErrorActionPreference = 'Stop'
$assunto = 'CN=Infosolut Tecnologia, O=Infosolut Tecnologia, C=BR'
$saida = Join-Path $PSScriptRoot 'infosolut-codesign.cer'

$existente = @(Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert | Where-Object { $_.Subject -eq $assunto -and $_.NotAfter -gt (Get-Date) })
if ($existente.Count -gt 0) {
    Write-Host "Já existe um certificado válido neste PC; nada foi criado."
    $existente | Format-Table Thumbprint, NotAfter -AutoSize
    Write-Host "Para exportar de novo só a parte pública:"
    Write-Host "  Export-Certificate -Cert Cert:\CurrentUser\My\<impressão digital> -FilePath '$saida' -Type CERT"
    exit 0
}

$cert = New-SelfSignedCertificate -Type Custom `
    -Subject $assunto `
    -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 `
    -KeySpec Signature -KeyUsage DigitalSignature `
    -KeyExportPolicy NonExportable `
    -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={critical}{text}ca=false') `
    -NotAfter (Get-Date).AddYears(5) `
    -CertStoreLocation Cert:\CurrentUser\My `
    -FriendlyName 'Infosolut - assinatura de código'

Export-Certificate -Cert $cert -FilePath $saida -Type CERT | Out-Null

Write-Host ''
Write-Host 'Certificado criado (a chave privada ficou só neste PC, não exportável).'
Write-Host "Impressão digital (SHA-1): $($cert.Thumbprint)"
Write-Host "Válido até:                $($cert.NotAfter)"
Write-Host "Parte pública:             $saida"
Write-Host ''
Write-Host 'Para o agente (p2p_certificado_windows.go), copie estes dois valores:'
Write-Host "  infosolutCertDigital = `"$($cert.Thumbprint)`""
Write-Host "  infosolutCertDER     = `"$([Convert]::ToBase64String($cert.RawData))`""
