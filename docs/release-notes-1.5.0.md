## 🧹 v1.5.0 — o log para de crescer sem limite

Correção de um defeito que ninguém percebia: o log JSONL era append-only, sem teto
nenhum. Quem deixasse o monitor rodando por horas acumulava dezenas de megabytes em
disco — chegou a 74 MB — sem nenhum aviso.

- **Rotação do log.** Cada arquivo tem no máximo **8 MB**. Ao chegar no teto, ele vira
  `cmdwatch-log.jsonl.1`, o `.1` antigo vira `.2` e assim por diante, até **5 gerações**.
  O log nunca passa de ~40 MB em disco.
- **Nada se perde.** Todas as linhas continuam sendo JSONL válido, apenas divididas entre
  os arquivos. Para reconstituir o log inteiro, é só concatená-los em ordem.
- **A rotação é best effort.** Se algo falhar no meio (arquivo travado por outro
  processo, por exemplo), o log continua aberto no mesmo arquivo em vez de parar.
- **Vale para os dois modos**, o do terminal e o do painel gráfico.

O log já existente maior que o teto não é apagado na hora: ele vira a geração `.1` e
continua no disco até a rotação seguinte.

### 🔧 Ajustes

- `tests\TesteRotacao.cs` e `tools\testar-rotacao.ps1`: teste automatizado da rotação
  (rotação normal, arquivo pré-existente grande, integridade do JSONL, escrita
  concorrente e os padrões de produção).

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

> O SHA-256 é conferido na página da release: ele muda a cada versão.
