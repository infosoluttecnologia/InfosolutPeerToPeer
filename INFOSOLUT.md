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
  - compilação só para Windows x64 em `.github/workflows/infosolut-windows.yml`.
