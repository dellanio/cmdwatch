# Captura as imagens do README com dados controlados (.build\exemplo) e busca "exemplo":
# so as janelas/sessoes da demonstracao aparecem (nada de titulos de outros apps).
# Janelas visiveis: o painel e o console da demonstracao. Nada e encerrado alem do que o script abriu.
param([string]$Exe = "$PSScriptRoot\..\out\cmdwatch.exe", [string]$Dest = "$PSScriptRoot\..\docs",
      [int]$HeaderH = 26, [int]$RowH = 24,
      # idioma da interface nas capturas: pt-br para o README, en para a ficha da Store
      [ValidateSet('pt-br','en')][string]$Lang = 'pt-br')
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing
if (-not ('PW' -as [type])) { Add-Type -ReferencedAssemblies System.Drawing, Accessibility @"
using System; using System.Text; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class PW {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint f);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out RECT r, int s);
  public static void Shot(IntPtr h, string path) {
    RECT w; GetWindowRect(h, out w); RECT e;
    int rc = DwmGetWindowAttribute(h, 9, out e, Marshal.SizeOf(typeof(RECT)));
    if (rc != 0) e = w;
    Console.WriteLine("  shot " + path + ": win=" + (w.R-w.L) + "x" + (w.B-w.T) +
      " dwm=" + (e.R-e.L) + "x" + (e.B-e.T) + " rc=" + rc);
    using (Bitmap b = new Bitmap(w.R - w.L, w.B - w.T)) {
      using (Graphics g = Graphics.FromImage(b)) { IntPtr dc = g.GetHdc(); PrintWindow(h, dc, 2); g.ReleaseHdc(dc); }
      Rectangle c = new Rectangle(e.L - w.L, e.T - w.T, e.R - e.L, e.B - e.T);
      if (c.X < 0) c.X = 0; if (c.Y < 0) c.Y = 0;
      if (c.Width > b.Width - c.X) c.Width = b.Width - c.X;
      if (c.Height > b.Height - c.Y) c.Height = b.Height - c.Y;
      using (Bitmap o = b.Clone(c, b.PixelFormat)) o.Save(path, ImageFormat.Png);
    }
  }
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
  // filho cujo texto COMECA com o prefixo (o cartao de sessoes publica
  // "cartao_sessoes|linhas=..." na janela, para a automacao de UI)
  public static IntPtr FilhoPrefixo(IntPtr pai, string prefixo) {
    IntPtr achou = IntPtr.Zero;
    EnumChildWindows(pai, delegate (IntPtr h, IntPtr l) {
      var sb = new StringBuilder(256); GetWindowText(h, sb, 256);
      if (sb.ToString().StartsWith(prefixo)) { achou = h; return false; } return true; }, IntPtr.Zero);
    return achou;
  }
  public static IntPtr Filho(IntPtr pai, string texto) {
    IntPtr achou = IntPtr.Zero;
    EnumChildWindows(pai, delegate (IntPtr h, IntPtr l) {
      var sb = new System.Text.StringBuilder(64); GetWindowText(h, sb, 64);
      if (sb.ToString() == texto) { achou = h; return false; } return true; }, IntPtr.Zero);
    return achou;
  }
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
  // janelas de topo visiveis do processo (classe WinForms), exceto a principal
  public static IntPtr[] Topo(int pid, IntPtr principal) {
    var l = new System.Collections.Generic.List<IntPtr>();
    EnumWindows(delegate (IntPtr h, IntPtr x) {
      uint p; GetWindowThreadProcessId(h, out p);
      if (p == pid && h != principal && IsWindowVisible(h)) {
        var sb = new System.Text.StringBuilder(128); GetClassName(h, sb, 128);
        if (sb.ToString().StartsWith("WindowsForms10")) l.Add(h); }
      return true; }, IntPtr.Zero);
    return l.ToArray();
  }
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, string l);
  // caixa de texto mais alta (a busca do cabecalho) recebe o texto
  public static bool Buscar(IntPtr pai, string texto) {
    IntPtr melhor = IntPtr.Zero; int my = int.MaxValue;
    EnumChildWindows(pai, delegate (IntPtr h, IntPtr l) {
      var sb = new System.Text.StringBuilder(128); GetClassName(h, sb, 128);
      if (sb.ToString().ToUpper().Contains(".EDIT.")) { RECT r; GetWindowRect(h, out r); if (r.T < my) { my = r.T; melhor = h; } }
      return true; }, IntPtr.Zero);
    if (melhor == IntPtr.Zero) return false;
    SendMessage(melhor, 0x000C, IntPtr.Zero, texto); return true;
  }
  [DllImport("oleacc.dll")] static extern int AccessibleObjectFromWindow(IntPtr h, uint id, ref Guid iid, [MarshalAs(UnmanagedType.Interface)] out object o);
  // aciona um botao do painel pela acao padrao (sem mover o mouse)
  public static void Acionar(IntPtr h) {
    Guid iid = new Guid("618736E0-3C3D-11CF-810C-00AA00389B71"); object o;
    if (AccessibleObjectFromWindow(h, 0xFFFFFFFC, ref iid, out o) == 0 && o != null) ((Accessibility.IAccessible)o).accDoDefaultAction(0);
  }
  public static void Clique(IntPtr h, uint down, uint up, int x, int y, int mk) {
    IntPtr lp = (IntPtr)((y << 16) | (x & 0xFFFF));
    PostMessage(h, down, (IntPtr)mk, lp); PostMessage(h, up, IntPtr.Zero, lp);
  }
}
"@ }
$AE = [Windows.Automation.AutomationElement]; $TS = [Windows.Automation.TreeScope]
$AE = [Windows.Automation.AutomationElement]; $TS = [Windows.Automation.TreeScope]
Remove-Item Env:CMDWATCH_TEMA, Env:CMDWATCH_TESTE_PID_VELHO -EA 0
# scripts de exemplo em .build\exemplo (fora do git): dois .cmd longos, um visivel e um oculto
$demo = Join-Path (Resolve-Path "$PSScriptRoot\..").Path '.build\exemplo'
New-Item -ItemType Directory -Force $demo | Out-Null
Set-Content (Join-Path $demo 'exemplo-backup.cmd') "@echo off`r`ntitle exemplo - backup noturno`r`necho copiando relatorios`r`nwhere git`r`nping -n 3 127.0.0.1 >nul`r`ndir /b`r`nping -n 60 127.0.0.1 >nul" -Encoding ASCII
Set-Content (Join-Path $demo 'exemplo-sincroniza.cmd') "@echo off`r`necho sincronizando`r`nwhere cmd`r`nping -n 2 127.0.0.1 >nul`r`ngit --version`r`nping -n 60 127.0.0.1 >nul" -Encoding ASCII

# carga de CPU controlada, numa pasta SEM a palavra "exemplo": assim o processo
# so aparece quando a busca e "carga" e nao suja as outras capturas
$carga = Join-Path (Resolve-Path "$PSScriptRoot\..").Path '.build\carga'
New-Item -ItemType Directory -Force $carga | Out-Null
Set-Content (Join-Path $carga 'carga-cpu.cmd') "@echo off`r`ntitle carga de cpu`r`n:loop`r`nset /a n+=1`r`ngoto loop" -Encoding ASCII
# carga fora do Windows (node): e o processo que SOBREVIVE ao botao
# "Esconder Windows" - o cmd.exe de cima e do Windows e some da lista
$nodeDemo = $null
$nodeExe = (Get-Command node.exe -EA 0).Source
if ($nodeExe) {
  Set-Content (Join-Path $carga 'carga-cpu.js') "const t = Date.now(); while (Date.now() - t < 600000) { Math.sqrt(Date.now()); }" -Encoding ASCII
  $nodeDemo = Start-Process $nodeExe -ArgumentList "`"$(Join-Path $carga 'carga-cpu.js')`"" -WindowStyle Hidden -PassThru
}
# captura em PT-BR com os cartoes abertos: guarda o ui.cfg e o ajusta (restaurado no final)
$cfg = Join-Path $env:APPDATA 'cmdwatch\ui.cfg'; $cfgAntes = if (Test-Path $cfg) { [IO.File]::ReadAllText($cfg) } else { $null }
$cfgNovo = @(@(if ($cfgAntes -ne $null) { $cfgAntes -split "`r?`n" }) | Where-Object { $_ -and $_ -notmatch '^(recolhidos|lang|ocultarWin)=' }) + @("lang=$Lang", 'ocultarWin=0'); New-Item -ItemType Directory -Force (Split-Path $cfg) | Out-Null; [IO.File]::WriteAllText($cfg, ($cfgNovo -join "`r`n"))
$g = Start-Process $Exe -ArgumentList 'gui', '--quiet' -PassThru
for ($i = 0; $i -lt 40 -and $g.MainWindowHandle -eq 0; $i++) { Start-Sleep -Milliseconds 250; $g.Refresh() }
Start-Sleep 3
$h = $g.MainWindowHandle
# demonstracao num console visivel e outra oculta (duas sessoes reais)
$psi = New-Object Diagnostics.ProcessStartInfo 'cmd.exe', "/c `"$demo\exemplo-sincroniza.cmd`""
$psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.WorkingDirectory = $demo
$o = [Diagnostics.Process]::Start($psi)
Start-Sleep 2
$v = Start-Process cmd.exe -ArgumentList '/c', "`"$demo\exemplo-backup.cmd`"" -WorkingDirectory $demo -PassThru
# processo de carga (sem janela): alimenta a aba "Processos CPU"
$cargaProc = Start-Process cmd.exe -ArgumentList '/c', "`"$carga\carga-cpu.cmd`"" -WorkingDirectory $carga -WindowStyle Hidden -PassThru
Start-Sleep 9
# busca "exemplo" na barra superior: so as sessoes e janelas da demonstracao
if (-not [PW]::Buscar($h, 'exemplo')) { 'busca nao encontrada' }
Start-Sleep 2
# clique na primeira sessao: o fluxo mostra so ela
$t = [PW]::Filho($h, 'tabelaSessoes')
[PW]::SetForegroundWindow($h) | Out-Null; Start-Sleep -Milliseconds 400
[PW]::Clique($t, 0x201, 0x202, 30, $HeaderH + [int]($RowH / 2), 1)
Start-Sleep 2
[PW]::Shot($h, (Join-Path $Dest 'dashboard.png'))
# menu de contexto (composto sobre o painel) e dialogo de confirmacao, cancelado com ESC
[PW]::Clique($t, 0x204, 0x205, 30, $HeaderH + [int]($RowH / 2), 2)
Start-Sleep -Milliseconds 800
$m = @([PW]::Topo($g.Id, $h))
if ($m.Count) {
  $tmp = Join-Path $env:TEMP 'cmdw-menu.png'; [PW]::Shot($m[0], $tmp)
  $pt = Join-Path $env:TEMP 'cmdw-painel.png'; [PW]::Shot($h, $pt)
  $mr = New-Object PW+RECT; [void][PW]::GetWindowRect($m[0], [ref]$mr)
  $wr = New-Object PW+RECT; [void][PW]::GetWindowRect($h, [ref]$wr)
  $base = [Drawing.Image]::FromFile($pt); $mi = [Drawing.Image]::FromFile($tmp)
  $gr = [Drawing.Graphics]::FromImage($base); $gr.DrawImage($mi, $mr.L - $wr.L - 7, $mr.T - $wr.T); $gr.Dispose()
  # recorte em volta do menu
  $x = [Math]::Max(0, $mr.L - $wr.L - 260); $y = [Math]::Max(0, $mr.T - $wr.T - 120)
  $cw = [Math]::Min($base.Width - $x, 760); $ch = [Math]::Min($base.Height - $y, 300)
  $crop = New-Object Drawing.Bitmap $cw, $ch; $gc = [Drawing.Graphics]::FromImage($crop)
  $gc.DrawImage($base, (New-Object Drawing.Rectangle 0, 0, $cw, $ch), (New-Object Drawing.Rectangle $x, $y, $cw, $ch), [Drawing.GraphicsUnit]::Pixel); $gc.Dispose()
  $crop.Save((Join-Path $Dest 'menu-contexto.png'), [Drawing.Imaging.ImageFormat]::Png)
  $crop.Dispose(); $base.Dispose(); $mi.Dispose(); Remove-Item $tmp, $pt -EA 0
  $r = New-Object PW+RECT; [void][PW]::GetWindowRect($m[0], [ref]$r)
  [PW]::Clique($m[0], 0x201, 0x202, [int](($r.R - $r.L) / 2), ($r.B - $r.T) - 15, 1)
  Start-Sleep -Milliseconds 900
  $d = @([PW]::Topo($g.Id, $h))
  if ($d.Count) { [PW]::Shot($d[0], (Join-Path $Dest 'confirmacao.png')); [PW]::PostMessage($d[0], 0x100, [IntPtr]0x1B, [IntPtr]::Zero) | Out-Null; "ok: menu e dialogo" }
  else { 'dialogo nao abriu' }
} else { 'menu nao abriu' }
Start-Sleep 1
# cartao "Janelas detectadas" recolhido numa linha (seta do cabecalho) e aberto de novo
$rec = [PW]::Filho($h, 'recolher_janelas')
if ($rec -ne [IntPtr]::Zero) {
  [PW]::Acionar($rec); Start-Sleep -Milliseconds 1200
  [PW]::Shot($h, (Join-Path $Dest 'recolhido.png')); 'ok: recolhido'
  [PW]::Acionar($rec); Start-Sleep -Milliseconds 600
} else { 'seta de recolher nao encontrada' }
Start-Sleep 1
# aba "Processos CPU" do cartao de sessoes: a busca "carga" filtra a lista de
# processos pelo processo de carga (linha de comando legivel, sem expor
# processos reais da maquina) e o clique na aba troca o cartao de conteudo
if (-not [PW]::Buscar($h, 'carga')) { 'busca nao encontrada' }
Start-Sleep 3
$cart = [PW]::FilhoPrefixo($h, 'cartao_sessoes')
if ($cart -ne [IntPtr]::Zero) {
  [PW]::Clique($cart, 0x201, 0x202, 230, 20, 1)
  Start-Sleep 2
  [PW]::Shot($h, (Join-Path $Dest 'processos-cpu.png')); 'ok: aba de cpu'
} else { 'cartao de sessoes nao encontrado' }
Start-Sleep 1
# botao "Esconder Windows": a lista perde o cmd.exe (que e do Windows) e
# mantem o processo de carga que roda fora da pasta do Windows
$bWin = [PW]::Filho($h, 'btnOcultarWindows')
if ($bWin -ne [IntPtr]::Zero) {
  [PW]::Acionar($bWin); Start-Sleep 3
  [PW]::Shot($h, (Join-Path $Dest 'ocultar-windows.png')); 'ok: esconder windows'
  [PW]::Acionar($bWin); Start-Sleep 1
} else { 'botao de esconder windows nao encontrado' }
Start-Sleep 1
try { $g.CloseMainWindow() | Out-Null; if (-not $g.WaitForExit(4000)) { $g.Kill() } } catch {}
foreach ($p in @($v, $o, $cargaProc, $nodeDemo)) { try { if ($p -and -not $p.HasExited) { Get-CimInstance Win32_Process -Filter "ParentProcessId=$($p.Id)" | % { Stop-Process -Id $_.ProcessId -Force -EA 0 }; $p.Kill() } } catch {} }
if ($cfgAntes -ne $null) { [IO.File]::WriteAllText($cfg, $cfgAntes) } else { Remove-Item $cfg -EA 0 }
