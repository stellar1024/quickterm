using System.Drawing.Drawing2D;

namespace QuickTerm;

internal sealed class RoundedButton : Button
{
    private bool _hover;
    private bool _pressed;

    public int CornerRadius { get; set; } = 12;
    public Color HoverColor { get; set; } = Color.FromArgb(94, 234, 212);
    public Color PressedColor { get; set; } = Color.FromArgb(20, 184, 166);

    public RoundedButton()
    {
        SetStyle(ControlStyles.UserPaint |
                 ControlStyles.AllPaintingInWmPaint |
                 ControlStyles.OptimizedDoubleBuffer |
                 ControlStyles.ResizeRedraw |
                 ControlStyles.SupportsTransparentBackColor, true);
        FlatStyle = FlatStyle.Flat;
        FlatAppearance.BorderSize = 0;
        BackColor = Color.FromArgb(45, 212, 191);
        ForeColor = Color.FromArgb(6, 26, 23);
        Font = new Font("Microsoft YaHei UI", 10.5F, FontStyle.Bold);
        Cursor = Cursors.Hand;
    }

    protected override void OnMouseEnter(EventArgs e)
    {
        _hover = true;
        Invalidate();
        base.OnMouseEnter(e);
    }

    protected override void OnMouseLeave(EventArgs e)
    {
        _hover = false;
        _pressed = false;
        Invalidate();
        base.OnMouseLeave(e);
    }

    protected override void OnMouseDown(MouseEventArgs mevent)
    {
        _pressed = true;
        Invalidate();
        base.OnMouseDown(mevent);
    }

    protected override void OnMouseUp(MouseEventArgs mevent)
    {
        _pressed = false;
        Invalidate();
        base.OnMouseUp(mevent);
    }

    protected override void OnPaint(PaintEventArgs pevent)
    {
        Graphics g = pevent.Graphics;
        Color background = Parent?.BackColor ?? Color.FromArgb(11, 18, 32);
        g.Clear(background);
        g.SmoothingMode = SmoothingMode.AntiAlias;

        Rectangle rect = new Rectangle(0, 0, Width - 1, Height - 1);
        using GraphicsPath path = CreateRoundedRect(rect, CornerRadius);
        Color fill = _pressed ? PressedColor : _hover ? HoverColor : BackColor;
        using (var brush = new SolidBrush(fill))
        {
            g.FillPath(brush, path);
        }

        // 键盘焦点指示
        if (Focused)
        {
            using var focusBrush = new Pen(Color.FromArgb(120, 6, 26, 23), 1.5f);
            Rectangle inner = Rectangle.Inflate(rect, -3, -3);
            using GraphicsPath focusPath = CreateRoundedRect(inner, Math.Max(1, CornerRadius - 3));
            g.DrawPath(focusBrush, focusPath);
        }

        TextRenderer.DrawText(
            g,
            Text,
            Font,
            rect,
            Enabled ? ForeColor : Color.FromArgb(140, 6, 26, 23),
            TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
    }

    private static GraphicsPath CreateRoundedRect(Rectangle bounds, int radius)
    {
        int d = radius * 2;
        var path = new GraphicsPath();
        if (d <= 0)
        {
            path.AddRectangle(bounds);
            return path;
        }
        path.AddArc(bounds.X, bounds.Y, d, d, 180, 90);
        path.AddArc(bounds.Right - d, bounds.Y, d, d, 270, 90);
        path.AddArc(bounds.Right - d, bounds.Bottom - d, d, d, 0, 90);
        path.AddArc(bounds.X, bounds.Bottom - d, d, d, 90, 90);
        path.CloseFigure();
        return path;
    }
}
