using System;
using System.IO;
using CmdWatch;

// Teste da rotacao do log JSONL.
//
//   powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\testar-rotacao.ps1
//
// Compila sozinho (LogFile.cs + Lang.cs + este arquivo) e roda os casos.
// Sai com codigo 0 quando tudo passa.
internal static class TesteRotacao
{
    private static int _falhas;

    private static void Check(string nome, bool ok, string detalhe)
    {
        if (!ok) _falhas++;
        Console.WriteLine((ok ? "  ok   " : "  FALHA") + " | " + nome + (detalhe.Length > 0 ? " | " + detalhe : ""));
    }

    private static long Len(string p)
    {
        try { FileInfo fi = new FileInfo(p); return fi.Exists ? fi.Length : -1; }
        catch { return -2; }
    }

    private static int Main(string[] args)
    {
        string raiz = args.Length > 0 ? args[0] : Path.Combine(Path.GetTempPath(), "cmdwatch-rot");
        if (Directory.Exists(raiz)) Directory.Delete(raiz, true);
        Directory.CreateDirectory(raiz);

        // ---------- caso 1: rotacao normal ----------
        Console.WriteLine("caso 1: rotacao com teto de 64 KB");
        string l1 = Path.Combine(raiz, "a.jsonl");
        {
            RotatingWriter w = new RotatingWriter(l1, 65536, 3);
            for (int i = 0; i < 2000; i++) w.WriteLine(new string('x', 200) + " " + i);
            w.Close();
        }
        long m0 = Len(l1);
        Check("arquivo principal existe", m0 > 0, m0 + " bytes");
        Check("arquivo principal fica abaixo do teto", m0 <= 65536 + 220, m0 + " bytes");
        Check("geracao .1 existe", Len(l1 + ".1") > 0, Len(l1 + ".1") + " bytes");
        Check("geracao .2 existe", Len(l1 + ".2") > 0, Len(l1 + ".2") + " bytes");
        Check("geracao .3 existe", Len(l1 + ".3") > 0, Len(l1 + ".3") + " bytes");
        Check("geracao .4 nao existe", Len(l1 + ".4") < 0, "ausente");

        // ---------- caso 2: arquivo que ja estava grande ----------
        Console.WriteLine("caso 2: arquivo pre-existente maior que o teto");
        string l2 = Path.Combine(raiz, "b.jsonl");
        File.WriteAllText(l2, new string('y', 100000));
        {
            RotatingWriter w = new RotatingWriter(l2, 65536, 3);
            w.WriteLine("primeira linha depois da abertura");
            w.Close();
        }
        long m2 = Len(l2);
        Check("arquivo antigo foi para .1", Len(l2 + ".1") >= 100000, Len(l2 + ".1") + " bytes (conteudo antigo + a linha nova)");
        Check("arquivo principal recomecou pequeno", m2 >= 0 && m2 < 65536, m2 + " bytes");

        // ---------- caso 3: conteudo continua sendo JSONL valido ----------
        Console.WriteLine("caso 3: conteudo continua legivel");
        string l3 = Path.Combine(raiz, "c.jsonl");
        {
            RotatingWriter w = new RotatingWriter(l3, 65536, 3);
            for (int i = 0; i < 30; i++) w.WriteLine("{\"i\":" + i + "}");
            w.Close();
        }
        int linhas = 0; bool todasJson = true;
        foreach (string arq in Directory.GetFiles(raiz, "c.jsonl*"))
        {
            foreach (string linha in File.ReadAllLines(arq))
            {
                if (linha.Trim().Length == 0) continue;
                linhas++;
                if (!linha.StartsWith("{\"i\":")) todasJson = false;
            }
        }
        Check("nenhuma linha perdida", linhas == 30, linhas + " linhas");
        Check("todas as linhas sao JSONL", todasJson, todasJson ? "ok" : "linha corrompida");

        // ---------- caso 4: escrita concorrente nao quebra ----------
        Console.WriteLine("caso 4: escritas concorrentes");
        string l4 = Path.Combine(raiz, "d.jsonl");
        {
            RotatingWriter w = new RotatingWriter(l4, 65536, 3);
            System.Threading.Tasks.Parallel.For(0, 8, t =>
            {
                for (int i = 0; i < 50; i++) w.WriteLine(new string('z', 200) + "-linha-" + t + "-" + i);
            });
            w.Close();
        }
        int total = 0;
        foreach (string arq in Directory.GetFiles(raiz, "d.jsonl*"))
            total += File.ReadAllLines(arq).Length;
        Check("nenhuma escrita perdida sob concorrencia", total == 400, total + " linhas");

        // ---------- caso 5: os padroes de producao ----------
        Console.WriteLine("caso 5: padroes de producao (8 MB x 5 geracoes)");
        string l5 = Path.Combine(raiz, "e.jsonl");
        {
            RotatingWriter w = new RotatingWriter(l5, RotatingWriter.MaxBytesPadrao, RotatingWriter.GeracoesPadrao);
            for (int i = 0; i < 55000; i++) w.WriteLine(new string('p', 2000) + " " + i);
            w.Close();
        }
        long total5 = 0;
        foreach (string arq in Directory.GetFiles(raiz, "e.jsonl*")) total5 += Len(arq);
        Check("padrao gera ate 5 geracoes", File.Exists(l5 + ".5") && !File.Exists(l5 + ".6"), "arquivos em disco: " + Directory.GetFiles(raiz, "e.jsonl*").Length);
        Check("teto total em disco fica perto de 40 MB", total5 <= 6 * RotatingWriter.MaxBytesPadrao, (total5 / 1048576) + " MB");

        Console.WriteLine(_falhas == 0 ? "RESULTADO: todos os testes passaram" : "RESULTADO: " + _falhas + " falha(s)");
        return _falhas == 0 ? 0 : 1;
    }
}
