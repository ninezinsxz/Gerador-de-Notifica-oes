# Ícones personalizados

Esta pasta controla o ícone do app e o ícone que aparece **à esquerda** de cada notificação no iPhone.

## Arquivos

| Arquivo | Onde aparece |
| --- | --- |
| `icone-principal.png` | Ícone padrão do app e da notificação |
| `icone-1.png` | Ícone alternativo 1 |
| `icone-2.png` | Ícone alternativo 2 |
| `icone-3.png` | Ícone alternativo 3 |
| `icone-4.png` | Ícone alternativo 4 |
| `icone-5.png` | Ícone alternativo 5 |
| `icone-6.png` | Ícone alternativo 6 |

Pode enviar PNG, JPG ou WebP. O build recorta o centro, gera um PNG `1024x1024` sem transparência e não depende de instalar pacotes extras. Não use logotipos de outras empresas se você não tiver direito de usá-los.

## Como trocar pelo GitHub, inclusive no iPhone

1. Abra este repositório no navegador do iPhone ou do computador.
2. Entre na pasta `IconesPersonalizados`.
3. Toque no arquivo que deseja trocar, por exemplo `icone-1.png`.
4. Use **Replace** / **Substituir** ou envie um arquivo novo com o mesmo nome.
5. Confirme o commit na branch do app.
6. O GitHub Actions inicia o **Build IPA** sozinho.
7. Quando o job terminar, baixe o artefato **GeradorNotificacoes-ipa** e instale de novo.

O workflow converte cada PNG para `1024x1024` sem transparência, copia para o catálogo de ícones e gera um IPA novo. Não é preciso abrir o Xcode.

## No app

Depois de instalar o IPA novo, abra o Gerador de Notificações e toque no ícone desejado em **Ícone da notificação (lado esquerdo)**. O iPhone troca o ícone do app, e as próximas notificações usam esse mesmo ícone à esquerda.
