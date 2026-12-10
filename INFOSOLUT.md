# InfosolutPeerToPeer

Versão modificada do [RustDesk](https://github.com/rustdesk/rustdesk), distribuída pela Infosolut
junto com o Agente Infosolut para o acesso remoto aos computadores dos clientes.

- Licença: a mesma do RustDesk, **GNU AGPL-3.0** (arquivo `LICENCE`). Os avisos de autoria originais
  foram mantidos. O código-fonte completo de cada versão distribuída fica neste repositório público,
  branch `infosolut`.
- Modificado pela Infosolut a partir de dezembro de 2026. O que muda em relação ao RustDesk:
  - nome do programa `InfosolutPeerToPeer` (executável, serviço `InfosolutPeerToPeer`, pastas de
    configuração e instalador) e empresa Infosolut nas propriedades do arquivo (`src/infosolut.rs`,
    `Cargo.toml`, `flutter/windows/runner/Runner.rc`);
  - servidor e chave pública da Infosolut fixos; sem ícone na bandeja; tela de configurações, conta e
    catálogo de endereços desativados; só senha permanente (`src/infosolut.rs`);
  - opção `--password-stdin`, que lê a senha permanente da entrada padrão em vez da linha de comando
    (`src/core_main.rs`);
  - ícone próprio (monitor), gerado por `res/infosolut/gerar_icones.go` a partir de
    `res/infosolut/icone.svg`;
  - compilação para Windows x64 em `.github/workflows/infosolut-windows.yml` e para Linux x86_64
    (.deb e .rpm, pacote/serviço/executável `infosolutpeertopeer`, sem captura DRM) em
    `.github/workflows/infosolut-linux.yml` + `res/infosolut/linux/empacotar.sh`.

## Assinatura

Certificado próprio (autoassinado) da Infosolut, com a chave só no SRV-APP (Cert:\LocalMachine\My, não exportável, nunca
no GitHub). `infosolut/criar-certificado.ps1` cria uma vez; `infosolut/assinar.ps1` assina o que o
workflow gerou. O Agente Infosolut instala a parte pública nos clientes e só instala um MSI com essa
assinatura e a soma SHA-256 esperada.

Ordem: o executável fica dentro do MSI, então assinar só o MSI deixa o `.exe` instalado sem assinatura.
- Hoje: baixar o artefato `InfosolutPeerToPeer-windows-x64-msi`, rodar no SRV-APP (C:\Central\assinatura) `assinar.ps1 -Arquivo <msi>` e
  hospedar esse MSI. A cadeia de confiança é o MSI assinado + a soma conferida pelo agente.
- Depois (proposta): baixar o artefato `-pasta`, `assinar.ps1 -Pasta <pasta>`, e montar o MSI com os
  arquivos já assinados (um segundo workflow que só empacota, recebendo a pasta assinada, ou WiX e
  Visual Studio Build Tools no SRV-APP) e assinar o MSI no fim.
