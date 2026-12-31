using System.Runtime.InteropServices;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace TimeAtmosphere;

static class Program
{
    [STAThread]
    static void Main(string[] args)
    {
        using var once = new Mutex(true, "TimeAtmosphere.Windows", out bool first);
        if (!first) return;
        ApplicationConfiguration.Initialize();
        Application.Run(new ClockForm(PickScreen(args)));
    }

    // 默认用最宽的那块屏；--screen 2 可以指定第几块
    static Screen PickScreen(string[] args)
    {
        var all = Screen.AllScreens;
        int i = Array.IndexOf(args, "--screen");
        if (i >= 0 && i + 1 < args.Length && int.TryParse(args[i + 1], out int n) && n >= 1 && n <= all.Length) return all[n - 1];
        return all.OrderByDescending(s => (double)s.Bounds.Width / s.Bounds.Height).First();
    }
}

sealed class ClockForm : Form
{
    readonly WebView2 view = new() { Dock = DockStyle.Fill, DefaultBackgroundColor = Color.FromArgb(5, 10, 28) };

    public ClockForm(Screen screen)
    {
        Text = "TimeAtmosphere";
        BackColor = Color.FromArgb(5, 10, 28);
        FormBorderStyle = FormBorderStyle.None;
        StartPosition = FormStartPosition.Manual;
        Bounds = screen.Bounds;
        Controls.Add(view);
    }

    protected override async void OnShown(EventArgs e)
    {
        base.OnShown(e);
        try
        {
            string data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "TimeAtmosphere");
            await view.EnsureCoreWebView2Async(await CoreWebView2Environment.CreateAsync(null, data));
        }
        catch (WebView2RuntimeNotFoundException)
        {
            MessageBox.Show("缺少 Microsoft Edge WebView2 运行时，请先从微软官网安装。", Text);
            Close();
            return;
        }
        var core = view.CoreWebView2;
        core.Settings.AreDefaultContextMenusEnabled = false;
        core.Settings.IsStatusBarEnabled = false;
        core.Settings.IsZoomControlEnabled = false;
        core.SetVirtualHostNameToFolderMapping("clock.example", Path.Combine(AppContext.BaseDirectory, "web"), CoreWebView2HostResourceAccessKind.Deny);
        core.WebMessageReceived += (_, m) => { if (m.TryGetWebMessageAsString() == "exit") Close(); };
        SetThreadExecutionState(ES_CONTINUOUS | ES_DISPLAY_REQUIRED);
        view.Source = new Uri("https://clock.example/index.html");
        view.Focus();
    }

    protected override void OnFormClosed(FormClosedEventArgs e)
    {
        SetThreadExecutionState(ES_CONTINUOUS);
        base.OnFormClosed(e);
    }

    const uint ES_CONTINUOUS = 0x80000000, ES_DISPLAY_REQUIRED = 0x00000002;
    [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint flags);
}
