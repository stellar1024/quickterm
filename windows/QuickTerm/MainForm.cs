using System.Reflection;

namespace QuickTerm;

public sealed class MainForm : Form
{
    private static readonly Color BackgroundColor = Color.FromArgb(11, 18, 32);
    private static readonly Color MutedColor = Color.FromArgb(148, 163, 184);
    private static readonly Color HintColor = Color.FromArgb(100, 116, 139);

    private readonly PictureBox _logo = new();
    private readonly Label _hint = new();
    private readonly RoundedButton _chooseButton = new();
    private string _lastDirectory = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
    private bool _prompting;
    private bool _launching;

    public MainForm()
    {
        Text = "QuickTerm";
        AutoScaleMode = AutoScaleMode.Dpi;
        AutoScaleDimensions = new SizeF(96F, 96F);
        ClientSize = new Size(480, 350);
        MinimumSize = new Size(480, 390);
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        BackColor = BackgroundColor;
        ForeColor = Color.White;
        Font = new Font("Microsoft YaHei UI", 9F);
        DoubleBuffered = true;
        try
        {
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        }
        catch
        {
            // 忽略图标加载失败
        }

        BuildLayout();
        EnableDragAndDrop(this);
    }

    private void BuildLayout()
    {
        var layout = new TableLayoutPanel
        {
            Dock = DockStyle.Fill,
            ColumnCount = 1,
            RowCount = 6,
            BackColor = BackgroundColor,
            Padding = new Padding(44, 34, 44, 22),
            Margin = Padding.Empty
        };
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100F));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));
        layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 48F));
        layout.RowStyles.Add(new RowStyle(SizeType.AutoSize));

        // Logo
        _logo.Size = new Size(84, 84);
        _logo.SizeMode = PictureBoxSizeMode.Zoom;
        _logo.BackColor = Color.Transparent;
        _logo.Anchor = AnchorStyles.None;
        _logo.Margin = new Padding(0, 0, 0, 10);
        _logo.Image = LoadLogo();
        layout.Controls.Add(_logo, 0, 0);

        // 标题
        var title = new Label
        {
            Text = "QuickTerm",
            Font = new Font("Microsoft YaHei UI", 22F, FontStyle.Bold),
            ForeColor = Color.White,
            BackColor = Color.Transparent,
            AutoSize = true,
            Anchor = AnchorStyles.None,
            Margin = Padding.Empty
        };
        layout.Controls.Add(title, 0, 1);

        // 副标题
        var subtitle = new Label
        {
            Text = "在终端中直接打开任意文件夹",
            Font = new Font("Microsoft YaHei UI", 10.5F),
            ForeColor = MutedColor,
            BackColor = Color.Transparent,
            AutoSize = true,
            Anchor = AnchorStyles.None,
            Margin = new Padding(0, 6, 0, 0)
        };
        layout.Controls.Add(subtitle, 0, 2);

        // 弹性空白
        var spacer = new Panel { Dock = DockStyle.Fill, BackColor = BackgroundColor, Margin = Padding.Empty };
        layout.Controls.Add(spacer, 0, 3);

        // 主按钮
        _chooseButton.Text = "选择文件夹";
        _chooseButton.Dock = DockStyle.Fill;
        _chooseButton.Margin = new Padding(0, 4, 0, 6);
        _chooseButton.Click += (_, _) => PromptForFolder();
        layout.Controls.Add(_chooseButton, 0, 4);

        // 提示
        _hint.Text = "也可以把文件夹拖到这个窗口";
        _hint.Font = new Font("Microsoft YaHei UI", 9F);
        _hint.ForeColor = HintColor;
        _hint.BackColor = Color.Transparent;
        _hint.AutoSize = true;
        _hint.Anchor = AnchorStyles.None;
        _hint.Margin = Padding.Empty;
        layout.Controls.Add(_hint, 0, 5);

        Controls.Add(layout);
    }

    private static Image? LoadLogo()
    {
        try
        {
            Assembly asm = Assembly.GetExecutingAssembly();
            using Stream? stream = asm.GetManifestResourceStream("QuickTerm.logo.png");
            if (stream is null) return null;
            using var memory = new MemoryStream();
            stream.CopyTo(memory);
            memory.Position = 0;
            using Image temp = Image.FromStream(memory);
            return new Bitmap(temp);
        }
        catch
        {
            return null;
        }
    }

    protected override void OnShown(EventArgs e)
    {
        base.OnShown(e);
        // 启动后立即弹出文件夹选择框，一步直达终端。
        BeginInvoke(new Action(PromptForFolder));
    }

    private void PromptForFolder()
    {
        if (_prompting || _launching) return;
        _prompting = true;
        try
        {
            using var dialog = new FolderBrowserDialog
            {
                Description = "选择要在终端中打开的文件夹",
                UseDescriptionForTitle = true,
                ShowNewFolderButton = true,
                InitialDirectory = Directory.Exists(_lastDirectory)
                    ? _lastDirectory
                    : Environment.GetFolderPath(Environment.SpecialFolder.UserProfile)
            };
            if (dialog.ShowDialog(this) == DialogResult.OK && !string.IsNullOrWhiteSpace(dialog.SelectedPath))
            {
                _lastDirectory = dialog.SelectedPath;
                Launch(dialog.SelectedPath);
            }
        }
        finally
        {
            _prompting = false;
        }
    }

    private void Launch(string directory)
    {
        if (_launching) return;
        _launching = true;

        if (TerminalLauncher.Open(directory))
        {
            BeginInvoke(new Action(Close));
            return;
        }

        _launching = false;
        MessageBox.Show(
            this,
            "无法启动终端。请确认系统已安装 Windows Terminal 或 PowerShell。",
            "QuickTerm",
            MessageBoxButtons.OK,
            MessageBoxIcon.Warning);
    }

    // MARK: - 拖拽文件夹

    private void EnableDragAndDrop(Control control)
    {
        control.AllowDrop = true;
        control.DragEnter += OnDragEnter;
        control.DragDrop += OnDragDrop;
        foreach (Control child in control.Controls)
        {
            EnableDragAndDrop(child);
        }
    }

    private void OnDragEnter(object? sender, DragEventArgs e)
    {
        if (TryGetDroppedDirectory(e.Data, out _))
        {
            e.Effect = DragDropEffects.Copy;
        }
        else
        {
            e.Effect = DragDropEffects.None;
        }
    }

    private void OnDragDrop(object? sender, DragEventArgs e)
    {
        if (TryGetDroppedDirectory(e.Data, out string? directory) && directory is not null)
        {
            _lastDirectory = directory;
            Launch(directory);
        }
    }

    private static bool TryGetDroppedDirectory(IDataObject? data, out string? directory)
    {
        directory = null;
        if (data is null || !data.GetDataPresent(DataFormats.FileDrop)) return false;
        if (data.GetData(DataFormats.FileDrop) is not string[] paths || paths.Length == 0) return false;
        if (!Directory.Exists(paths[0])) return false;
        directory = paths[0];
        return true;
    }
}
