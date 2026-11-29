using System;
using System.IO;
using System.Text;

namespace CmdWatch
{
    /// <summary>
    /// Resultado da abertura do log: onde ele foi de fato aberto, se teve que
    /// mudar de lugar e o que deu errado.
    /// </summary>
    internal sealed class LogOpen
    {
        /// <summary>Escritor pronto (null quando o log ficou desligado ou falhou).</summary>
        public RotatingWriter Writer;

        /// <summary>Caminho real do arquivo de log.</summary>
        public string Caminho = "";

        /// <summary>True quando o log foi para outro lugar porque o pedido nao cabia.</summary>
        public bool Movido;

        /// <summary>Motivo da falha (vazio quando deu certo).</summary>
        public string Erro = "";

        /// <summary>
        /// Aviso para o usuario, ja no idioma escolhido. Vazio quando esta
        /// tudo em ordem.
        /// </summary>
        public string Aviso()
        {
            if (Erro.Length > 0) return Lang.F("logFalhou", Erro);
            if (Movido) return Lang.F("logMovido", Caminho);
            return "";
        }
    }

    /// <summary>
    /// Decide onde o log JSONL pode ser gravado.
    ///
    /// O caminho padrao (cmdwatch-log.jsonl) e RELATIVO: ele nasce ao lado do
    /// script que o usuario executou. Isso e o comportamento de sempre e
    /// continua assim sempre que o diretorio atual permitir escrita.
    ///
    /// Mas o diretorio atual nem sempre permite: um instalador em "C:\Program
    /// Files", um pacote MSIX em "C:\Program Files\WindowsApps", uma pasta de
    /// rede ou um diretório removido no meio da sessao. Antes, a falha era
    /// engolida em silencio - o painel continuava funcionando, a tela de log
    /// abria vazia e ninguem entendia por que.
    ///
    /// Agora: caminho absoluto e intencao do usuario, entao respeitado (e o
    /// erro e reportado); caminho relativo que nao cabe cai para
    /// %LOCALAPPDATA%\cmdwatch e o usuario e avisado de onde o log foi parar.
    /// </summary>
    /// <summary>
    /// Escritor do log com rotacao: o arquivo nao cresce sem limite.
    ///
    /// O log JSONL e append-only e o monitor pode ficar horas no ar. Sem teto,
    /// ele vira um arquivo de dezenas de MB sem ninguem perceber (ja aconteceu
    /// de chegar a 74 MB). Aqui o arquivo principal tem tamanho maximo; quando
    /// estoura, ele vira .1, o .1 vira .2 e assim por diante, ate o ultimo
    /// ser apagado. O total em disco fica sempre abaixo do teto.
    /// </summary>
    internal sealed class RotatingWriter : IDisposable
    {
        /// <summary>Teto de cada arquivo, em bytes (8 MB).</summary>
        public const long MaxBytesPadrao = 8L * 1024 * 1024;

        /// <summary>
        /// Quantos arquivos antigos sao mantidos alem do atual. Com 8 MB por
        /// arquivo, o log ocupa no maximo ~40 MB em disco.
        /// </summary>
        public const int GeracoesPadrao = 5;

        private readonly string _caminho;
        private readonly long _maxBytes;
        private readonly int _geracoes;
        private readonly object _lock = new object();
        private StreamWriter _writer;
        private long _bytes;

        /// <summary>Abre o log para acrescer, ja com rotacao configurada.</summary>
        public RotatingWriter(string caminho, long maxBytes, int geracoes)
        {
            _caminho = caminho;
            _maxBytes = maxBytes < 64 * 1024 ? 64 * 1024 : maxBytes;
            _geracoes = geracoes < 1 ? 1 : geracoes;
            _writer = Criar();
            _bytes = Tamanho(_caminho);
        }

        /// <summary>Grava uma linha; rotaciona quando o teto for alcancado.</summary>
        public void WriteLine(string linha)
        {
            if (linha == null) return;
            lock (_lock)
            {
                if (_writer == null) return;
                try
                {
                    _writer.WriteLine(linha);
                    _bytes += Encoding.UTF8.GetByteCount(linha) + Environment.NewLine.Length;
                    if (_bytes >= _maxBytes) Rotacionar();
                }
                catch { }
            }
        }

        /// <summary>Descarrega o que estiver pendente.</summary>
        public void Flush()
        {
            lock (_lock) { try { if (_writer != null) _writer.Flush(); } catch { } }
        }

        /// <summary>Fecha o arquivo.</summary>
        public void Close()
        {
            lock (_lock)
            {
                try { if (_writer != null) { _writer.Flush(); _writer.Close(); _writer = null; } } catch { }
            }
        }

        public void Dispose() { Close(); }

        /// <summary>Abre (ou reabre) o arquivo principal em modo acrescer.</summary>
        private StreamWriter Criar()
        {
            string dir = Path.GetDirectoryName(_caminho);
            if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir)) Directory.CreateDirectory(dir);
            // sem BOM: JSONL com BOM quebra leitores estritos (jq e afins)
            return new StreamWriter(_caminho, true, new UTF8Encoding(false)) { AutoFlush = true };
        }

        /// <summary>Tamanho atual do arquivo em bytes (0 quando nao existe).</summary>
        private static long Tamanho(string caminho)
        {
            try
            {
                FileInfo fi = new FileInfo(caminho);
                return fi.Exists ? fi.Length : 0;
            }
            catch { return 0; }
        }

        /// <summary>
        /// Empurra o arquivo atual para .1 e abre um novo. Best effort: se algo
        /// falhar, o log continua aberto no mesmo arquivo em vez de parar.
        /// </summary>
        private void Rotacionar()
        {
            try
            {
                if (_writer != null) { _writer.Flush(); _writer.Close(); _writer = null; }

                string maisAntigo = _caminho + "." + _geracoes;
                if (File.Exists(maisAntigo)) File.Delete(maisAntigo);

                for (int i = _geracoes - 1; i >= 1; i--)
                {
                    string de = _caminho + "." + i;
                    string para = _caminho + "." + (i + 1);
                    if (File.Exists(de))
                    {
                        if (File.Exists(para)) File.Delete(para);
                        File.Move(de, para);
                    }
                }

                if (File.Exists(_caminho))
                {
                    if (File.Exists(_caminho + ".1")) File.Delete(_caminho + ".1");
                    File.Move(_caminho, _caminho + ".1");
                }

                _writer = Criar();
                _bytes = 0;
            }
            catch
            {
                try { if (_writer == null) { _writer = Criar(); _bytes = Tamanho(_caminho); } } catch { }
            }
        }
    }

    internal static class LogFile
    {
        /// <summary>Nome do arquivo de log usado quando nada e informado.</summary>
        public const string NomePadrao = "cmdwatch-log.jsonl";

        /// <summary>
        /// Abre o log para acrescer. Nunca lanca: devolve o resultado.
        /// </summary>
        public static LogOpen Abrir(string pedido)
        {
            LogOpen r = new LogOpen();
            if (pedido == null || pedido.Trim().Length == 0) return r;   // log desligado

            // caminho absoluto: a intencao do usuario manda - nao redireciona
            if (Path.IsPathRooted(pedido))
            {
                try
                {
                    r.Writer = Criar(pedido);
                    r.Caminho = pedido;
                    return r;
                }
                catch (Exception ex)
                {
                    r.Erro = ex.Message;
                    return r;
                }
            }

            // caminho relativo: primeiro ao lado do script (comportamento de sempre)
            try
            {
                string atual = Environment.CurrentDirectory;
                if (!string.IsNullOrEmpty(atual))
                {
                    string noAtual = Path.Combine(atual, pedido);
                    r.Writer = Criar(noAtual);
                    r.Caminho = noAtual;
                    return r;
                }
            }
            catch (Exception)
            {
                // sem escrita no diretorio atual (ou diretorio inexistente):
                // segue para a pasta de dados do usuario
            }

            // reserva: %LOCALAPPDATA%\cmdwatch (dentro do MSIX, essa pasta ja
            // e a pasta privada do pacote, que e gravavel)
            try
            {
                string baseLocal = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                if (string.IsNullOrEmpty(baseLocal))
                    baseLocal = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
                string pasta = Path.Combine(baseLocal, "cmdwatch");
                string reserva = Path.Combine(pasta, pedido);
                r.Writer = Criar(reserva);
                r.Caminho = reserva;
                r.Movido = true;
                return r;
            }
            catch (Exception ex)
            {
                r.Erro = ex.Message;
                return r;
            }
        }

        /// <summary>Cria o arquivo (e a pasta) e devolve o escritor com rotacao.</summary>
        private static RotatingWriter Criar(string caminho)
        {
            string dir = Path.GetDirectoryName(caminho);
            if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir))
                Directory.CreateDirectory(dir);
            return new RotatingWriter(caminho, RotatingWriter.MaxBytesPadrao, RotatingWriter.GeracoesPadrao);
        }
    }
}
