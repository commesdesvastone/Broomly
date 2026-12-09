// Broomly.exe — запускає вікно програми (PowerShell + WPF) без чорного вікна консолі.
// Broomly.exe --auto запускає тихе автоматичне чищення (для розкладу Windows).
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;

[assembly: AssemblyTitle("Broomly")]
[assembly: AssemblyProduct("Broomly")]
[assembly: AssemblyDescription("Broomly - cleaning and PC overview")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

static class Program
{
    [STAThread]
    static int Main(string[] args)
    {
        string dir = AppDomain.CurrentDomain.BaseDirectory;
        string appDir = Path.Combine(dir, "app");
        string script = Path.Combine(appDir, "broomly.ps1");
        if (args.Length > 0 && args[0] == "--auto") script = Path.Combine(appDir, "auto.ps1");
        if (!File.Exists(script))
        {
            System.Windows.Forms.MessageBox.Show("Не знайдено файли програми. Перевстанови Broomly.", "Broomly");
            return 1;
        }
        string ps = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe");
        ProcessStartInfo psi = new ProcessStartInfo(ps,
            "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \"" + script + "\"");
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        psi.WorkingDirectory = appDir;
        Process.Start(psi);
        return 0;
    }
}
