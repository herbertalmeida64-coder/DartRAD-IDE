// O arrancador da versão portátil do DartRAD IDE: um só .exe com a pasta Release dentro (o recurso
// "ide.zip"). Compila-se com o csc.exe do .NET Framework (C# 5) pelo installer\compilar_portatil.ps1.
//
//  1. Extrai o IDE para uma pasta NOVA do TEMP (DartRAD-Portatil-<guid>), a cada arranque: nunca corre
//     ficheiros que já lá estivessem.
//  2. Abre o IDE com DARTRAD_PORTATIL_DADOS = a pasta "DartRAD-Portatil-Dados" ao lado deste .exe. Se aí
//     não se pode escrever (um disco só de leitura), não a define, e o IDE usa %APPDATA%\DartRAD.
//  3. Espera que o IDE feche e apaga a pasta. O que ficar (um PC desligado a meio) limpa-se no arranque
//     seguinte, e só se nenhum IDE a estiver a usar.
using System;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

static class Arrancador
{
    const string Prefixo = "DartRAD-Portatil-";
    const string NomeExe = "dartrad_studio.exe";
    const string NomeTrinco = "em_uso.lock";
    const string NomeDados = "DartRAD-Portatil-Dados";
    const uint SoSystem32 = 0x00000800; // LOAD_LIBRARY_SEARCH_SYSTEM32

    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool SetDefaultDllDirectories(uint flags);

    static bool Pt
    {
        get { return CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "pt"; }
    }

    static string T(string pt, string en) { return Pt ? pt : en; }

    [STAThread]
    static int Main(string[] args)
    {
        // Este .exe corre muitas vezes na pasta das transferências: as DLL do sistema vêm só do System32.
        try { SetDefaultDllDirectories(SoSystem32); } catch (EntryPointNotFoundException) { }
        Application.EnableVisualStyles();

        string pasta = null;
        FileStream trinco = null;
        Process ide = null;
        Exception erro = null;
        using (Form aviso = CriarAviso())
        {
            Thread t = new Thread(delegate()
            {
                try
                {
                    LimparAntigas();
                    pasta = Path.Combine(Path.GetTempPath(), Prefixo + Guid.NewGuid().ToString("N"));
                    Directory.CreateDirectory(pasta);
                    trinco = new FileStream(Path.Combine(pasta, NomeTrinco), FileMode.CreateNew,
                        FileAccess.ReadWrite, FileShare.None);
                    Extrair(pasta);
                    ide = Abrir(Path.Combine(pasta, "ide"), args);
                    try { ide.WaitForInputIdle(15000); } catch (InvalidOperationException) { }
                }
                catch (Exception e) { erro = e; }
                aviso.BeginInvoke(new MethodInvoker(aviso.Close));
            });
            t.IsBackground = true;
            aviso.Shown += delegate { t.Start(); };
            Application.Run(aviso);
            t.Join();
        }

        int codigo = 1;
        if (erro != null)
        {
            MessageBox.Show(
                T("Não foi possível abrir o DartRAD IDE portátil.", "Could not open the portable DartRAD IDE.")
                    + "\n\n" + erro.Message,
                "DartRAD IDE", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
        else
        {
            ide.WaitForExit();
            codigo = ide.ExitCode;
        }
        if (trinco != null) trinco.Dispose();
        if (pasta != null) Apagar(pasta, 20);
        return codigo;
    }

    static Form CriarAviso()
    {
        Form f = new Form();
        f.Text = "DartRAD IDE";
        f.FormBorderStyle = FormBorderStyle.None;
        f.StartPosition = FormStartPosition.CenterScreen;
        f.ClientSize = new Size(340, 90);
        f.BackColor = Color.White;
        Label l = new Label();
        l.Dock = DockStyle.Fill;
        l.TextAlign = ContentAlignment.MiddleCenter;
        l.Font = new Font("Segoe UI", 11f);
        l.Text = T("A abrir o DartRAD IDE…", "Opening DartRAD IDE…");
        f.Controls.Add(l);
        return f;
    }

    static void Extrair(string pasta)
    {
        string destino = Path.Combine(pasta, "ide") + Path.DirectorySeparatorChar;
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("ide.zip"))
        {
            if (s == null) throw new InvalidDataException("ide.zip");
            using (ZipArchive zip = new ZipArchive(s, ZipArchiveMode.Read))
            {
                foreach (ZipArchiveEntry e in zip.Entries)
                {
                    string alvo = Path.GetFullPath(destino + e.FullName);
                    if (!alvo.StartsWith(destino, StringComparison.OrdinalIgnoreCase))
                        throw new InvalidDataException(e.FullName);
                    if (e.FullName.EndsWith("/") || e.FullName.EndsWith("\\"))
                    {
                        Directory.CreateDirectory(alvo);
                        continue;
                    }
                    Directory.CreateDirectory(Path.GetDirectoryName(alvo));
                    using (Stream de = e.Open())
                    using (FileStream para = new FileStream(alvo, FileMode.CreateNew, FileAccess.Write))
                        de.CopyTo(para);
                }
            }
        }
    }

    static Process Abrir(string pastaIde, string[] args)
    {
        ProcessStartInfo psi = new ProcessStartInfo(Path.Combine(pastaIde, NomeExe));
        psi.UseShellExecute = false;
        // A pasta atual fica a de quem abriu: o IDE resolve com ela um .radproj relativo.
        psi.WorkingDirectory = Environment.CurrentDirectory;
        StringBuilder linha = new StringBuilder();
        foreach (string a in args)
        {
            if (linha.Length > 0) linha.Append(' ');
            linha.Append(Citar(a));
        }
        psi.Arguments = linha.ToString();
        psi.EnvironmentVariables.Remove("DARTRAD_PORTATIL_DADOS");
        string dados = PastaDados();
        if (dados != null) psi.EnvironmentVariables["DARTRAD_PORTATIL_DADOS"] = dados;
        return Process.Start(psi);
    }

    // A pasta das definições ao lado do .exe, ou null se aí não se pode escrever.
    static string PastaDados()
    {
        try
        {
            string exe = Assembly.GetExecutingAssembly().Location;
            string dados = Path.Combine(Path.GetDirectoryName(exe), NomeDados);
            Directory.CreateDirectory(dados);
            string prova = Path.Combine(dados, Guid.NewGuid().ToString("N") + ".tmp");
            using (new FileStream(prova, FileMode.CreateNew, FileAccess.Write, FileShare.None, 16,
                FileOptions.DeleteOnClose)) { }
            return dados;
        }
        catch (IOException) { return null; }
        catch (UnauthorizedAccessException) { return null; }
    }

    // Um argumento na linha de comando do Windows (regras do CommandLineToArgvW).
    static string Citar(string a)
    {
        if (a.Length > 0 && a.IndexOfAny(new char[] { ' ', '\t', '"' }) < 0) return a;
        StringBuilder r = new StringBuilder("\"");
        int barras = 0;
        foreach (char c in a)
        {
            if (c == '\\') { barras++; continue; }
            if (c == '"') { r.Append('\\', 2 * barras + 1).Append('"'); barras = 0; continue; }
            r.Append('\\', barras).Append(c);
            barras = 0;
        }
        return r.Append('\\', 2 * barras).Append('"').ToString();
    }

    // As pastas de arranques que não chegaram a limpar-se. Só as que têm o trinco livre e cujo IDE já não corre.
    static void LimparAntigas()
    {
        foreach (string d in Directory.GetDirectories(Path.GetTempPath(), Prefixo + "*"))
        {
            Guid g;
            if (!Guid.TryParseExact(Path.GetFileName(d).Substring(Prefixo.Length), "N", out g)) continue;
            if ((File.GetAttributes(d) & FileAttributes.ReparsePoint) != 0) continue;
            if (!Livre(Path.Combine(d, NomeTrinco))) continue;
            string exe = Path.Combine(Path.Combine(d, "ide"), NomeExe);
            if (File.Exists(exe) && !Livre(exe)) continue;
            Apagar(d, 1);
        }
    }

    static bool Livre(string ficheiro)
    {
        try
        {
            using (new FileStream(ficheiro, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) return true;
        }
        catch (IOException) { return false; }
        catch (UnauthorizedAccessException) { return false; }
    }

    // O Directory.Delete do .NET não segue ligações: apaga a ligação, nunca o destino.
    static void Apagar(string pasta, int tentativas)
    {
        for (int i = 0; i < tentativas; i++)
        {
            try { Directory.Delete(pasta, true); return; }
            catch (DirectoryNotFoundException) { return; }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            if (i + 1 < tentativas) Thread.Sleep(250);
        }
    }
}
