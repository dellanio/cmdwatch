# Guia de publicação na Microsoft Store — CMDWatcher

Estado verificado em 29/11/2026, no Partner Center. A release 1.4.0 já está no
GitHub, no Scoop e no winget (PR #489709). Na Microsoft Store, a submissão 1 do
produto MSIX está **completa** e esperando apenas o clique em
**Submit for certification**.

## 1. Identidade do produto (lida no Partner Center)

| Valor | Campo |
|---|---|
| `DellanioAlencar.CMDWatcher` | Package/Identity/Name |
| `CN=27263E4E-C345-4314-8106-51F5BFDDDF9B` | Package/Identity/Publisher |
| `Dellanio Alencar` | PublisherDisplayName |
| `DellanioAlencar.CMDWatcher_c8ncaygsbb6qw` | PFN |
| `9NRCDB97SZLM` | Store ID do produto MSIX |
| `1152921505702528986` | Id da submissão 1 |

O produto **MSIX já existia** com o nome "CMDWatcher" (status *Not submitted*).
O produto do executável chama-se "CMDWatcher EXE". Não foi preciso renomear nem
excluir nada.

## 2. A CLI da Microsoft Store não funciona nesta conta

A conta do Partner Center é de **desenvolvedor individual**: a aba *Microsoft
Entra applications* (Account settings → User management) simplesmente não existe,
e a rota `/usermanagement/entraapplications` responde *"You are not authorized for
this action"*. Consequência:

```
D:\ferramentas\msstore-cli\msstore.exe apps list
-> 400 {"code":"Unauthorized","message":"A valid account could not be found with given authorization token."}
```

O token é emitido (o segredo do aplicativo do Entra vale), mas o Partner Center não
consegue mapear o aplicativo para uma conta. **Toda a submissão foi feita pelo
site.** Para destravar a CLI seria preciso associar o aplicativo do Entra
`2b57a6fc-8aa4-4672-bae7-ebe3d748d624` com a função **Manager** — o que exige
uma conta de empresa com administrador global no tenant.

## 3. O que foi feito no Partner Center

| Seção | Situação | O que foi feito |
|---|---|---|
| Pricing and availability | Complete | Preço base **US$ 0 (Free)** — limite da conta de desenvolvedor individual. Todos os mercados. |
| Properties | Complete | Categoria *Developer tools*, sem dados pessoais, política de privacidade, site e suporte do GitHub. |
| Age ratings | Complete | IARC: app type "All Other App Types", 9 perguntas respondidas "No". Resultado gerado: **IARC 3+**, ESRB Everyone, PEGI 3+, USK Everyone, DJCTQ (Brasil) All ages. |
| Packages | Complete | `cmdwatch_1.4.0.0_x64.msix` (442,7 KB), estado **Validated**, família "Windows 10/11 Desktop". Aviso esperado: `runFullTrust` requer aprovação. |
| Store listings | Complete | EN (languageid 4) e PT-BR (languageid 74), ambas com 6 capturas, 8 *Product features*, descrição e novidades. |
| Submission options | Complete | Publicação automática ao aprovar a certificação + justificativa do `runFullTrust` (469 caracteres). |

## 4. Pacote enviado

Regerado com a identidade real:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File D:\projetos-pessoal\CMDWatcher\tools\gerar-msix.ps1 `
  -IdentityName "DellanioAlencar.CMDWatcher" `
  -Publisher "CN=27263E4E-C345-4314-8106-51F5BFDDDF9B" `
  -PublisherDisplayName "Dellanio Alencar"
```

Saída: `out\msix\cmdwatch_1.4.0.0_x64.msix` (453.283 bytes). A versão do pacote
tem que ser `x.y.z.0` e **maior ou igual** à do `cmdwatch.exe` embutido (hoje
`1.4.0.0`) — o Windows bloqueia instalar um pacote com versão menor que o app.

## 5. Imagens da loja

`tools\gera-imagens-store.ps1` gera tudo a partir de `assets\icon-master.png`,
sobre o fundo `#171717` do produto:

| Arquivo | Tamanho | Slot na Store |
|---|---|---|
| `store-icon-300x300.png` | 300x300 | 1:1 App tile icon |
| `store-icon-150x150.png` | 150x150 | 1:1 (tile pequeno) |
| `store-icon-71x71.png` | 71x71 | 1:1 (tile minúsculo) |
| `store-poster-1440x2160.png` | 1440x2160 | 9:16 Poster art (obrigatório no Xbox) |
| `store-boxart-2160x2160.png` | 2160x2160 | 1:1 Box art |
| `store-hero-1920x1080.png` | 1920x1080 | 16:9 Super hero art |

Saída: `out\store\`.

Capturas de tela: 6 em inglês em `docs\store\en\` e 6 em português em `docs\`.
Regerar as de inglês depois de uma nova versão:

```
powershell -NoProfile -ExecutionPolicy Bypass -File D:\projetos-pessoal\CMDWatcher\tools\captura-readme.ps1 -Lang en -Dest D:\projetos-pessoal\CMDWatcher\docs\store\en
```

## 6. Passo que falta

1. *Product submission → **Submit for certification***.
2. A Microsoft revisa o pacote (normalmente alguns dias úteis). O aviso de
   `runFullTrust` é revisto junto.
3. Depois da aprovação, a publicação é automática (opção padrão escolhida em
   *Submission options*). Para segurar a publicação até um clique manual, troque
   para *Don't publish this submission until I select Publish now*.

## 7. Detalhes que costumam travar a revisão

- **Sem assinatura**: o pacote foi enviado sem assinatura; a Store assina na
  publicação. Isso é esperado para envio pelo Partner Center.
- **`runFullTrust`**: recurso restrito que exige justificativa. A justificativa
  enviada descreve as APIs Win32 usadas (CreateToolhelp32Snapshot,
  NtQuerySystemInformation, EnumWindows, SetWinEventHook out-of-context) e
  afirma que o app não injeta código, não altera memória de outros processos e
  só encerra processo após confirmação explícita do usuário.
- **Sem rede, sem telemetria, sem conta** — o app funciona offline.
- **Teste**: abrir o app, abrir um Prompt de Comando e executar um `.cmd` já faz
  a sessão aparecer no painel. Boa forma de demonstrar na revisão.
