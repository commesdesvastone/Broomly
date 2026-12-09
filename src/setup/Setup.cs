// BroomlySetup.exe — встановлює Broomly для поточного користувача (без прав адміністратора).
// Той самий файл, скопійований як uninstall.exe, видаляє програму:  uninstall.exe /uninstall
// Ключ /S — без вікон (для тестів).
using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Broomly Setup")]
[assembly: AssemblyProduct("Broomly")]
[assembly: AssemblyDescription("Broomly installer")]
[assembly: AssemblyVersion("1.0.1.0")]
[assembly: AssemblyFileVersion("1.0.1.0")]

static class Setup
{
    public const string Version = "1.0.1";
    const string UninstallKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\Broomly";
    const string TaskName = "Broomly-Auto";

    public static string InstallDir
    {
        get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Programs\Broomly"); }
    }
    static string DataDir
    {
        get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Broomly"); }
    }
    static string StartMenuLink
    {
        get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), "Broomly.lnk"); }
    }
    static string DesktopLink
    {
        get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), "Broomly.lnk"); }
    }

    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

    [STAThread]
    static int Main(string[] args)
    {
        bool silent = false, uninstall = false;
        foreach (string a in args)
        {
            string x = a.ToLowerInvariant();
            if (x == "/s" || x == "--silent") silent = true;
            if (x == "/uninstall" || x == "--uninstall") uninstall = true;
        }
        try { SetProcessDPIAware(); } catch { }
        Application.EnableVisualStyles();

        if (uninstall)
        {
            if (!silent && MessageBox.Show("Видалити Broomly з цього комп'ютера?", "Broomly", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return 0;
            try { Uninstall(); }
            catch (Exception e) { if (!silent) MessageBox.Show("Не вдалося видалити: " + e.Message, "Broomly"); return 2; }
            if (!silent) MessageBox.Show("Broomly видалено.", "Broomly");
            return 0;
        }
        if (silent)
        {
            try { Install(true); return 0; } catch (Exception e) { Console.Error.WriteLine(e); return 2; }
        }
        Application.Run(new SetupForm());
        return 0;
    }

    public static void Install(bool desktopShortcut)
    {
        string dir = InstallDir;
        Directory.CreateDirectory(dir);
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("payload.zip"))
        using (ZipArchive zip = new ZipArchive(s, ZipArchiveMode.Read))
        {
            foreach (ZipArchiveEntry e in zip.Entries)
            {
                string target = Path.GetFullPath(Path.Combine(dir, e.FullName));
                if (!target.StartsWith(dir, StringComparison.OrdinalIgnoreCase)) continue;
                if (string.IsNullOrEmpty(e.Name)) { Directory.CreateDirectory(target); continue; }
                Directory.CreateDirectory(Path.GetDirectoryName(target));
                e.ExtractToFile(target, true);
            }
        }
        string self = Application.ExecutablePath;
        string uninst = Path.Combine(dir, "uninstall.exe");
        if (!string.Equals(Path.GetFullPath(self), Path.GetFullPath(uninst), StringComparison.OrdinalIgnoreCase))
            File.Copy(self, uninst, true);

        string exe = Path.Combine(dir, "Broomly.exe");
        CreateShortcut(StartMenuLink, exe, dir);
        if (desktopShortcut) CreateShortcut(DesktopLink, exe, dir);

        using (RegistryKey k = Registry.CurrentUser.CreateSubKey(UninstallKey))
        {
            k.SetValue("DisplayName", "Broomly");
            k.SetValue("DisplayVersion", Version);
            k.SetValue("Publisher", "Broomly");
            k.SetValue("DisplayIcon", exe);
            k.SetValue("InstallLocation", dir);
            k.SetValue("UninstallString", "\"" + uninst + "\" /uninstall");
            k.SetValue("QuietUninstallString", "\"" + uninst + "\" /uninstall /S");
            k.SetValue("NoModify", 1, RegistryValueKind.DWord);
            k.SetValue("NoRepair", 1, RegistryValueKind.DWord);
            k.SetValue("EstimatedSize", (int)(DirSize(dir) / 1024), RegistryValueKind.DWord);
        }
    }

    static void Uninstall()
    {
        RunHidden("schtasks.exe", "/Delete /TN " + TaskName + " /F");
        TryDelete(StartMenuLink);
        TryDelete(DesktopLink);
        Registry.CurrentUser.DeleteSubKeyTree(UninstallKey, false);
        try { if (Directory.Exists(DataDir)) Directory.Delete(DataDir, true); } catch { }

        string dir = InstallDir;
        if (!Directory.Exists(dir)) return;
        string self = Path.GetFullPath(Application.ExecutablePath);
        foreach (string f in Directory.GetFiles(dir, "*", SearchOption.AllDirectories))
            if (!string.Equals(Path.GetFullPath(f), self, StringComparison.OrdinalIgnoreCase)) TryDelete(f);
        // Папку з uninstall.exe прибирає cmd після того, як цей процес закриється
        ProcessStartInfo psi = new ProcessStartInfo("cmd.exe", "/c ping 127.0.0.1 -n 3 >nul & rmdir /s /q \"" + dir + "\"");
        psi.CreateNoWindow = true; psi.UseShellExecute = false; psi.WindowStyle = ProcessWindowStyle.Hidden;
        Process.Start(psi);
    }

    static void CreateShortcut(string path, string target, string workDir)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        Type t = Type.GetTypeFromProgID("WScript.Shell");
        object sh = Activator.CreateInstance(t);
        object lnk = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, sh, new object[] { path });
        Type lt = lnk.GetType();
        lt.InvokeMember("TargetPath", BindingFlags.SetProperty, null, lnk, new object[] { target });
        lt.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, lnk, new object[] { workDir });
        lt.InvokeMember("IconLocation", BindingFlags.SetProperty, null, lnk, new object[] { target + ",0" });
        lt.InvokeMember("Description", BindingFlags.SetProperty, null, lnk, new object[] { "Broomly - чищення і огляд ПК" });
        lt.InvokeMember("Save", BindingFlags.InvokeMethod, null, lnk, null);
    }

    static void RunHidden(string file, string args)
    {
        try
        {
            ProcessStartInfo psi = new ProcessStartInfo(file, args);
            psi.CreateNoWindow = true; psi.UseShellExecute = false;
            Process p = Process.Start(psi);
            p.WaitForExit(10000);
        }
        catch { }
    }

    static void TryDelete(string f) { try { if (File.Exists(f)) File.Delete(f); } catch { } }

    static long DirSize(string d)
    {
        long s = 0;
        foreach (string f in Directory.GetFiles(d, "*", SearchOption.AllDirectories)) s += new FileInfo(f).Length;
        return s;
    }
}

class SetupForm : Form
{
    static readonly Color Bg = Color.FromArgb(14, 16, 22);
    static readonly Color Card = Color.FromArgb(23, 26, 35);
    static readonly Color Muted = Color.FromArgb(138, 145, 166);
    static readonly Color AccentA = Color.FromArgb(34, 211, 238);
    static readonly Color AccentB = Color.FromArgb(139, 92, 246);

    CheckBox desktop, launch;
    Button go;
    Label status;
    bool done;

    public SetupForm()
    {
        Text = "Встановлення Broomly";
        AutoScaleMode = AutoScaleMode.Dpi;
        AutoScaleDimensions = new SizeF(96F, 96F);
        ClientSize = new Size(520, 340);
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Bg;
        ForeColor = Color.White;
        Font = new Font("Segoe UI", 10F);
        try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

        PictureBox logo = new PictureBox();
        logo.Location = new Point(32, 30); logo.Size = new Size(64, 64); logo.SizeMode = PictureBoxSizeMode.Zoom;
        try { logo.Image = new Icon(Icon, 64, 64).ToBitmap(); } catch { }
        Controls.Add(logo);

        Label title = new Label();
        title.Text = "Broomly"; title.Font = new Font("Segoe UI Semibold", 22F);
        title.Location = new Point(110, 28); title.AutoSize = true;
        Controls.Add(title);

        Label sub = new Label();
        sub.Text = "Чищення та огляд комп'ютера · версія " + Setup.Version;
        sub.ForeColor = Muted; sub.Location = new Point(113, 70); sub.AutoSize = true;
        Controls.Add(sub);

        Label where = new Label();
        where.Text = "Буде встановлено для тебе (права адміністратора не потрібні):\n" + Setup.InstallDir;
        where.ForeColor = Muted; where.Font = new Font("Segoe UI", 9F);
        where.Location = new Point(32, 118); where.Size = new Size(460, 44);
        Controls.Add(where);

        desktop = MakeCheck("Ярлик на робочому столі", 172);
        launch = MakeCheck("Запустити Broomly після встановлення", 204);

        status = new Label();
        status.ForeColor = Muted; status.Location = new Point(32, 290); status.Size = new Size(250, 24);
        Controls.Add(status);

        go = new Button();
        go.Text = "Встановити";
        go.Font = new Font("Segoe UI Semibold", 11F);
        go.FlatStyle = FlatStyle.Flat; go.FlatAppearance.BorderSize = 0;
        go.ForeColor = Color.White; go.BackColor = AccentB;
        go.Size = new Size(190, 46); go.Location = new Point(298, 268);
        go.Cursor = Cursors.Hand;
        go.Paint += PaintButton;
        go.Click += OnGo;
        Controls.Add(go);
    }

    CheckBox MakeCheck(string text, int y)
    {
        CheckBox c = new CheckBox();
        c.Text = text; c.Checked = true; c.AutoSize = true;
        c.Location = new Point(32, y); c.ForeColor = Color.White;
        c.FlatStyle = FlatStyle.Flat;
        Controls.Add(c);
        return c;
    }

    void PaintButton(object sender, PaintEventArgs e)
    {
        Button b = (Button)sender;
        e.Graphics.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
        using (System.Drawing.Drawing2D.LinearGradientBrush br = new System.Drawing.Drawing2D.LinearGradientBrush(b.ClientRectangle, AccentA, AccentB, 25F))
        {
            if (!b.Enabled) { br.LinearColors = new Color[] { Color.FromArgb(60, 70, 90), Color.FromArgb(60, 70, 90) }; }
            e.Graphics.FillRectangle(br, b.ClientRectangle);
        }
        TextRenderer.DrawText(e.Graphics, b.Text, b.Font, b.ClientRectangle, Color.White,
            TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
    }

    void OnGo(object sender, EventArgs e)
    {
        if (done)
        {
            if (launch.Checked)
            {
                try { Process.Start(Path.Combine(Setup.InstallDir, "Broomly.exe")); } catch { }
            }
            Close();
            return;
        }
        go.Enabled = false;
        status.Text = "Встановлюю…";
        Refresh();
        try
        {
            Setup.Install(desktop.Checked);
            done = true;
            status.Text = "Готово! Broomly є в меню «Пуск».";
            status.ForeColor = Color.FromArgb(94, 234, 212);
            go.Text = launch.Checked ? "Запустити" : "Закрити";
            desktop.Enabled = false;
            launch.Enabled = false;
        }
        catch (Exception ex)
        {
            status.Text = "Помилка: " + ex.Message;
            status.ForeColor = Color.FromArgb(248, 113, 113);
        }
        go.Enabled = true;
        go.Invalidate();
    }
}
