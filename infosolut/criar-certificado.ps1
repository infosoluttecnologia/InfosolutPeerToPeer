# Cria, UMA vez, o certificado de assinatura de código da Infosolut no SRV-APP (autoassinado).
# Rode como administrador do SRV-APP (pode ser por Invoke-Command):
#   powershell -ExecutionPolicy Bypass -File .\infosolut\criar-certificado.ps1
#
# - A chave privada fica só na loja deste computador e NÃO pode ser exportada. Padrão: LocalMachine\My (o SRV-APP;
#   por acesso remoto o Windows não cria chave na loja do usuário). Só administradores usam a chave.
# - Nenhum .pfx nem senha é gravado. Sai só o certificado PÚBLICO (infosolut\infosolut-codesign.cer),
#   que vai embutido no agente para os computadores confiarem nos programas assinados por ele.
# - Serve só para assinar código (EKU 1.3.6.1.5.5.7.3.3); não é autoridade certificadora (CA=false),
#   então não emite outros certificados nem serve para sites.
param([string]$Loja = 'Cert:\LocalMachine\My')
$ErrorActionPreference = 'Stop'
$assunto = 'CN=Infosolut Tecnologia, O=Infosolut Tecnologia, C=BR'
$saida = Join-Path $PSScriptRoot 'infosolut-codesign.cer'

$existente = @(Get-ChildItem $Loja -CodeSigningCert | Where-Object { $_.Subject -eq $assunto -and $_.NotAfter -gt (Get-Date) })
if ($existente.Count -gt 0) {
    Write-Host "Já existe um certificado válido neste PC; nada foi criado."
    $existente | Format-Table Thumbprint, NotAfter -AutoSize
    Write-Host "Para exportar de novo só a parte pública:"
    Write-Host "  Export-Certificate -Cert $Loja\<impressão digital> -FilePath '$saida' -Type CERT"
    exit 0
}

$cert = New-SelfSignedCertificate -Type Custom `
    -Subject $assunto `
    -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 `
    -KeySpec Signature -KeyUsage DigitalSignature `
    -KeyExportPolicy NonExportable `
    -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={critical}{text}ca=false') `
    -NotAfter (Get-Date).AddYears(5) `
    -CertStoreLocation $Loja `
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
