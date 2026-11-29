## ✨ v1.4.0 — painel redesenhado

A janela do cmdwatch foi refeita do zero em estilo industrial: cantos retos, amarelo ácido
sobre quase-preto e um layout que cabe mais do que importa na mesma tela.

![O painel redesenhado](https://github.com/dellanio/cmdwatch/blob/main/docs/dashboard.png)

- **Novo shell** — barra lateral retrátil (vira ícones quando a janela fica estreita),
  busca global no cabeçalho e uma faixa de indicadores ao vivo: sessões ativas, janelas
  detectadas, CPU, memória, comandos executados e tempo de monitoramento.
- **Ícone novo** do produto — a mesma identidade na barra de tarefas, na bandeja e no
  Explorer. O `assets\icon-master.png` é a fonte e o `tools\Generate-Icon.ps1` gera os
  `.ico` a partir dele.
- **O inglês passa a ser o idioma padrão.** Português (Brasil) continua disponível, a
  escolha fica salva no `ui.cfg` e a troca continua no rodapé do painel.
- **Empacotamento para a Microsoft Store** — gerador do MSIX (`tools\gerar-msix.ps1`),
  ficha da loja em EN e PT-BR, política de privacidade e capturas em inglês. A submissão
  está preparada e só depende da conta do Partner Center.

### 🔧 Ajustes

- A barra lateral passa para o modo de ícones quando a janela é estreita, em vez de
  espremer o conteúdo.
- As capturas do README e da loja foram refeitas com a interface nova (em PT-BR e em
  inglês).
- O build agora grava **ProductName** e **ProductVersion** no executável e a CI confere
  esses valores antes de publicar — é o que a SignPath exige para assinar o binário.

### 📦 Instalar

Scoop (sem aviso do SmartScreen):

    scoop bucket add dellanio https://github.com/dellanio/scoop-bucket
    scoop install cmdwatch

Ou pelo winget, quando o manifesto for aprovado:

    winget install dellanio.cmdwatch

Ou direto do navegador (o arquivo baixado pelo navegador recebe o Mark-of-the-Web e o
Windows pode mostrar o aviso do SmartScreen até o arquivo ganhar reputação).

### 🔒 Privacidade

Sem rede, sem telemetria e sem conta: o cmdwatch lê os processos da máquina, mostra o que
está rodando e nada sai do seu computador.

### 🔏 Assinatura de código (code signing)

Este projeto participa do programa da [SignPath Foundation](https://signpath.org/):

> Free code signing provided by [SignPath.io](https://about.signpath.io/), certificate by [SignPath Foundation](https://signpath.org/)

Este executável **ainda não está assinado**: a Fundação SignPath ainda não aprovou o
projeto. A assinatura entra a partir da primeira release aprovada.

A política completa (papéis, privacidade, desinstalação) está no
[README](https://github.com/dellanio/cmdwatch#code-signing-policy).

| | |
|---|---|
| SHA-256 | `92F9E6C1B698D6B97040A2BEB5FBA446923A2363B0E7083A739CB4A47C699FF5` |

    92F9E6C1B698D6B97040A2BEB5FBA446923A2363B0E7083A739CB4A47C699FF5  cmdwatch.exe
