# Gerador de Notificações

Aplicativo nativo para iPhone, feito em SwiftUI, que agenda **notificações locais reais** com `UNUserNotificationCenter`. Os avisos funcionam offline, aparecem com a tela bloqueada e não usam o rótulo de site comum em atalhos da web.

O projeto inclui um `project.yml` do XcodeGen e um fluxo do GitHub Actions que gera um arquivo `GeradorNotificacoes.ipa` **sem assinatura**, pronto para sideload no AltStore, SideStore, Sideloadly, ESign ou TrollStore.

## O que o app faz

- Pede permissão de notificações e mostra o status ao vivo, com atalho para os Ajustes se o acesso estiver negado.
- Permite escolher qualquer foto da galeria, com pré-visualização, troca e remoção.
- Oferece dois modos de exibição:
  - **Avatar personalizado**: usa `INSendMessageIntent` para tentar colocar a foto à esquerda do banner, como em uma conversa. A mesma foto também é anexada, para aparecer mesmo quando a reassinatura do sideload remove o entitlement de comunicação.
  - **Imagem anexa padrão**: anexa a foto com `UNNotificationAttachment` para miniatura e imagem expandida.
- Personaliza remetente/título, subtítulo, mensagem e atraso inicial (`Agora (2s)`, `5s`, `10s`, `30s`, `1 min`).
- Aceita quantidade livre, com atalhos `1`, `5`, `10`, `20` e `50`, além de intervalo de `1s`, `2s`, `5s`, `10s` ou segundos personalizados.
- Respeita o limite real da Apple de **64 notificações pendentes por app**: agenda o que couber, mostra pendentes e fila, repõe automaticamente com o app aberto e oferece **Agendar próximo lote** e **Cancelar pendentes**.
- Pode enviar uma notificação prévia antes de cada aviso principal, com modelos **Pix gerado**, **Boleto gerado** ou texto personalizado. Cada par ocupa 2 vagas, então um lote imediato comporta até 32 pares.

## Como gerar o IPA

O repositório já traz o workflow `.github/workflows/build-ipa.yml`. Ele roda em `macos-latest` a cada push, pull request ou disparo manual.

1. Envie o código para o GitHub.
2. Abra a aba **Actions** e aguarde o job **Build IPA**.
3. Baixe o artefato **GeradorNotificacoes-ipa**.
4. Extraia se necessário e instale `GeradorNotificacoes.ipa` com AltStore, SideStore, Sideloadly, ESign ou TrollStore.

O build usa:

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project GeradorNotificacoes.xcodeproj -scheme GeradorNotificacoes -configuration Release -sdk iphoneos -derivedDataPath build CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
```

Depois o `.app` é colocado em `Payload/GeradorNotificacoes.app` e compactado em `GeradorNotificacoes.ipa`.

## Como abrir no Xcode

É necessário um Mac com Xcode 15 ou superior e o [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
xcodegen generate
open GeradorNotificacoes.xcodeproj
```

O alvo mínimo é iOS 16.0, apenas iPhone, arquitetura `arm64`.

## Uso no iPhone

1. Abra o app e toque em **Solicitar permissão**.
2. Escolha uma foto, o modo de exibição e o texto do aviso.
3. Defina atraso, quantidade e intervalo.
4. Se quiser, ative **Enviar notificação antes (prévia)**.
5. Toque em **Enviar notificações** e bloqueie a tela para ver o aviso nativo.

Se a quantidade passar do espaço livre nas 64 vagas, o restante fica na fila. Mantenha o app aberto para repor os próximos avisos conforme os anteriores forem entregues. Se o iOS suspender o app, reabra-o para continuar o lote.

## Observações

- O IPA gerado pelo GitHub Actions sai sem assinatura. A ferramenta de sideload faz a assinatura no aparelho ou com o seu Apple ID.
- O avatar à esquerda do banner depende do entitlement de notificações de comunicação. AltStore, SideStore e Sideloadly com Apple ID gratuito costumam remover esse entitlement. Nesses casos a foto escolhida continua aparecendo como miniatura anexa. TrollStore e ESign conseguem preservar o avatar com mais frequência.
- Depois de instalar um IPA novo, envie as notificações de novo. Avisos já entregues não mudam a foto.
- Fotos muito grandes são redimensionadas antes do envio para caber no formato aceito pelas notificações locais.
