# Guia de publicação na Microsoft Store — CMDWatcher

Estado verificado em 28/11/2026. Nenhum item foi publicado: a GitHub, o Scoop e a
Microsoft Store estão todos pendentes de ação no Partner Center.

## 1. O que já está pronto (verificado)

| Item | Onde | Situação |
|---|---|---|
| Pacote MSIX gerado | `out\msix\cmdwatch_1.3.2.0_x64.msix` | 453 KB, empacotamento validado (`makeappx` ok) |
| Manifesto com placeholders | `packaging\msix\AppxManifest.template.xml` | `@@NAME@@`, `@@PUBLISHER@@`, `@@VERSION@@`, `@@PUBDISPLAY@@` |
| Gerador do pacote | `tools\gerar-msix.ps1` | monta o layout, gera os logos a partir de `assets\icon-master.png` e chama o `makeappx` |
| Texto da ficha (EN e PT-BR) | `packaging\store\listing.md` | descrição curta, descrição, termos de busca, justificativa do `runFullTrust` |
| Capturas em inglês (6) | `docs\store\en\*.png` | 1440x880, geradas por `tools\captura-readme.ps1 -Lang en` |
| Capturas em português (6) | `docs\*.png` | as do README |
| Ícone da loja | `assets\icon-preview.png` | 512x512 |
| Política de privacidade | `docs\PRIVACY.md` | EN e PT-BR |
| CLI da Store | `D:\ferramentas\msstore-cli\msstore.exe` | v0.4.4.3, instalado e **configurado** |

Configuração que a CLI já tem guardada (`msstore info`):

| Chave | Valor |
|---|---|
| Seller Id | `96485690` |
| Tenant Id | `7e17ed9c-e99f-47f7-959f-55bb8fc501d7` |
| Client Id (aplicativo do Entra) | `2b57a6fc-8aa4-4672-bae7-ebe3d748d624` |

## 2. Bloqueio atual (medido)

`msstore apps list` falha:

```
GET https://manage.devcenter.microsoft.com/v1.0/my/applications?*
-> 400 {"code":"Unauthorized","message":"A valid account could not be found with given authorization token."}
```

O token é emitido (o segredo do aplicativo do Entra vale), mas o Partner Center não
consegue mapear o aplicativo para uma conta. Falta a associação do aplicativo do
Entra com a conta do Partner Center.

## 3. Caminho A — com a CLI (recomendado, conta de empresa)

1. No **Partner Center**: *Account settings → User management → aba Microsoft Entra
   applications → Add Microsoft Entra application*. Escolha o aplicativo
   `2b57a6fc-8aa4-4672-bae7-ebe3d748d624` e dê a ele a função **Manager**.
   (Se o Partner Center pedir para associar um tenant antes, associe o
   `7e17ed9c-e99f-47f7-959f-55bb8fc501d7`.) É preciso entrar com uma conta que
   seja Manager e tenha permissão de administrador global no tenant.
2. Confirme:
   ```
   D:\ferramentas\msstore-cli\msstore.exe apps list
   ```
   O produto tem que aparecer. Enquanto der `Unauthorized`, o passo 3 não funciona.

## 4. Caminho B — sem a CLI (conta de desenvolvedor individual)

Se a aba *Microsoft Entra applications* não existir na conta (conta individual sem
tenant de empresa), a CLI não funciona: a submissão é feita na mão pelo site.

1. No Partner Center, crie o produto e reserve o nome (veja a seção 5).
2. *Product → Packages → upload do pacote*: envie
   `out\msix\cmdwatch_<versão>_x64.msix`.
3. Preencha a ficha com o texto de `packaging\store\listing.md`, as capturas de
   `docs\store\en\` e o ícone `assets\icon-preview.png`.
4. Envie para certificação.

## 5. Produto e identidade (a informação que só você tem)

O nome "CMDWatcher" está com o produto EXE/MSI. Escolha uma das duas:

- **renomear ou excluir** o produto EXE/MSI e reservar "CMDWatcher" para o MSIX
  (recomendado: a ficha, o manifesto e o nome do app já assumem esse nome); ou
- criar o MSIX com outro nome, como **"CMDWatcher Monitor"**.

Depois de criar/reservar o produto, em *Product → Product identity*, leia e anote:

| Valor | Campo | Exemplo provisório |
|---|---|---|
| `Package/Identity/Name` | Identity Name | `Dellanio.CMDWatcher` |
| `Package/Identity/Publisher` | Publisher (DN) | `CN=Dellanio` |
| — | PublisherDisplayName | `Dellanio` |

## 6. Gerar o pacote com a identidade real

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File D:\projetos-pessoal\CMDWatcher\tools\gerar-msix.ps1 `
  -IdentityName '<Package/Identity/Name>' `
  -Publisher '<Package/Identity/Publisher>' `
  -PublisherDisplayName '<PublisherDisplayName>'
```

Saída: `out\msix\cmdwatch_<versão>_x64.msix`. A versão vem do `FileVersion` do
`out\cmdwatch.exe` e precisa ser `x.y.z.0` (a Store recusa o resto).

## 7. Enviar como rascunho (Caminho A)

```powershell
D:\ferramentas\msstore-cli\msstore.exe publish `
  -i D:\projetos-pessoal\CMDWatcher\out\msix `
  -id <ProductId> `
  --noCommit
```

`--noCommit` deixa a submissão como **rascunho**: ela aparece no Partner Center e
**não** vai para certificação. O `ProductId` sai de `msstore apps list`.

## 8. Antes de enviar

- A versão do MSIX tem que ser **maior ou igual** à do `cmdwatch.exe` dentro do
  pacote (o Windows bloqueia instalar um pacote com versão menor que o app).
  Hoje o exe é `1.3.2.0`; se a 1.4.0 for publicada antes, gere o MSIX com o exe
  novo e a versão `1.4.0.0`.
- As capturas em `docs\store\en\` mostram o cabeçalho com `v1.3.2`. Se sair a
  1.4.0 antes da submissão, regere com:
  ```
  powershell -NoProfile -ExecutionPolicy Bypass -File D:\projetos-pessoal\CMDWatcher\tools\captura-readme.ps1 -Lang en -Dest D:\projetos-pessoal\CMDWatcher\docs\store\en
  ```
- A ficha em `packaging\store\listing.md` está pronta em EN e PT-BR, com a
  justificativa do `runFullTrust` (a Store exige justificativa para recurso
  restrito).
- Sem assinatura: o pacote vai sem assinatura e a Store assina na publicação.
