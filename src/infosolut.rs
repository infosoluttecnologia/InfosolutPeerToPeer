// InfosolutPeerToPeer: versão do RustDesk (AGPL-3.0, https://github.com/rustdesk/rustdesk) com o nome,
// o servidor e as restrições da Infosolut fixos no próprio programa, sem depender de custom.txt.
// O código-fonte completo desta versão fica público em
// https://github.com/infosoluttecnologia/InfosolutPeerToPeer (exigência da licença AGPL).

use base::config::keys;
use hbb_common::config;

pub const APP_NAME: &str = "InfosolutPeerToPeer";
// Servidor próprio. A chave é a PÚBLICA do servidor (não é segredo); a mesma do agente Infosolut.
pub const SERVIDOR: &str = "infosolut.dnsalias.com";
pub const CHAVE: &str = "C8aCnvIMNPwUzMT9+QtFzu1gaKsFN9ag8HvQA2XD2HU=";
// Avisos de conexão aberta/fechada (e sinal de vida) vão para a Central, que fecha a guia do P2P e guarda o
// histórico de acessos. Sem isto o RustDesk mandava para SERVIDOR:21114, que não tem essa API.
pub const API: &str = "https://portal.infosolut.com.br";

/// Aplica o nome e as opções fixas. Chamada antes de qualquer leitura da configuração (o nome define
/// as pastas, o serviço e os canais internos), em todo processo: serviço, janela e linha de comando.
pub fn aplicar() {
    *config::APP_NAME.write().unwrap() = APP_NAME.to_owned();

    // Fixas: o cliente não consegue trocar o servidor nem a chave (o valor salvo é ignorado).
    let mut fixas = config::OVERWRITE_SETTINGS.write().unwrap();
    fixas.insert(keys::OPTION_CUSTOM_RENDEZVOUS_SERVER.to_owned(), SERVIDOR.to_owned());
    fixas.insert(keys::OPTION_KEY.to_owned(), CHAVE.to_owned());
    fixas.insert(keys::OPTION_API_SERVER.to_owned(), API.to_owned());
    // Sinal de vida sem conexão aberta: o máximo que o programa aceita (5 min), para não pesar na Central.
    fixas.insert(keys::OPTION_API_IDLE_HEARTBEAT_INTERVAL_SECONDS.to_owned(), "300".to_owned());
    // Só a senha permanente que o agente define (e guarda no cofre da Central) abre a conexão.
    fixas.insert(keys::OPTION_VERIFICATION_METHOD.to_owned(), "use-permanent-password".to_owned());
    drop(fixas);

    let mut embutidas = config::BUILTIN_SETTINGS.write().unwrap();
    for k in [
        keys::OPTION_HIDE_TRAY, // sem ícone perto do relógio
        keys::OPTION_HIDE_SECURITY_SETTINGS,
        keys::OPTION_HIDE_NETWORK_SETTINGS,
        keys::OPTION_HIDE_SERVER_SETTINGS,
        keys::OPTION_HIDE_PROXY_SETTINGS,
        keys::OPTION_HIDE_WEBSOCKET_SETTINGS,
        keys::OPTION_HIDE_STOP_SERVICE,
        keys::OPTION_HIDE_HELP_CARDS,
        // O agente (SYSTEM) ainda grava a senha e confere opções pela linha de comando.
        keys::OPTION_ALLOW_COMMAND_LINE_SETTINGS_WHEN_SETTINGS_DISABLED,
    ] {
        embutidas.insert(k.to_owned(), "Y".to_owned());
    }
    drop(embutidas);

    // Sem a tela de Configurações, sem conta e sem catálogo de endereços na janela.
    let mut rigidas = config::HARD_SETTINGS.write().unwrap();
    for k in ["disable-settings", "disable-account", "disable-ab"] {
        rigidas.insert(k.to_owned(), "Y".to_owned());
    }
}

/// Lê a senha permanente da entrada padrão (uma linha), para ela não aparecer na linha de comando do
/// processo (visível a outros programas e a ferramentas de inventário). Uso: `--password-stdin`.
pub fn ler_senha_stdin() -> Option<String> {
    let mut linha = String::new();
    std::io::stdin().read_line(&mut linha).ok()?;
    let senha = linha.trim_end_matches(['\r', '\n']).to_owned();
    (!senha.is_empty()).then_some(senha)
}

#[cfg(test)]
mod tests {
    #[test]
    fn aplicar_fixa_nome_servidor_e_bandeja() {
        super::aplicar();
        assert_eq!(crate::get_app_name(), super::APP_NAME);
        assert_eq!(crate::get_builtin_option(base::config::keys::OPTION_HIDE_TRAY), "Y");
        assert!(hbb_common::config::is_disable_settings());
        assert_eq!(
            hbb_common::config::Config::get_option(base::config::keys::OPTION_CUSTOM_RENDEZVOUS_SERVER),
            super::SERVIDOR
        );
    }
}
