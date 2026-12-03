using System;
using System.Drawing;
using System.Windows.Forms;
using TRAC_NGHIEM.BLL;

namespace TRAC_NGHIEM.Forms
{
    public class FrmDangKyThi : Form
    {
        private readonly NghiepVuThiBLL service = new NghiepVuThiBLL();
        private readonly ComboBox lop = new ComboBox(), mon = new ComboBox(), level = new ComboBox();
        private readonly NumericUpDown lan = new NumericUpDown(), count = new NumericUpDown(), minutes = new NumericUpDown();
        private readonly DateTimePicker date = new DateTimePicker();
        private readonly DataGridView grid = new DataGridView();
        public FrmDangKyThi()
        {
            Text = "Chuẩn bị thi"; BackColor = Color.FromArgb(241, 245, 249); Font = new Font("Segoe UI", 10F); Padding = new Padding(4);
            FlowLayoutPanel bar = new FlowLayoutPanel { Dock = DockStyle.Top, Height = 140, AutoScroll = true };
            lop.DropDownStyle = mon.DropDownStyle = level.DropDownStyle = ComboBoxStyle.DropDownList; level.Items.AddRange(new object[] { "A", "B", "C" }); level.SelectedIndex = 0;
            lan.Minimum = 1; lan.Maximum = 2; count.Minimum = 10; count.Maximum = 100; minutes.Minimum = 5; minutes.Maximum = 60;
            date.Format = DateTimePickerFormat.Custom; date.CustomFormat = "dd/MM/yyyy HH:mm"; date.Width = 170;
            Add(bar, "Mã lớp", lop, 100); Add(bar, "Mã môn", mon, 80); Add(bar, "Trình độ", level, 60); Add(bar, "Lần", lan, 50); Add(bar, "Số câu", count, 60); Add(bar, "Phút", minutes, 60); Add(bar, "Ngày giờ", date, 170);
            bar.Controls.Add(Button("Kiểm tra số câu", delegate { Check(); })); bar.Controls.Add(Button("Đăng ký", delegate { Save(); })); bar.Controls.Add(Button("Làm mới", delegate { RefreshRows(); }));
            grid.Dock = DockStyle.Fill; grid.ReadOnly = true; grid.AllowUserToAddRows = false; grid.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
            Controls.Add(grid); Controls.Add(bar); Load += delegate { Run(delegate { lop.DisplayMember = "TENLOP"; lop.ValueMember = "MALOP"; lop.DataSource = new LopBLL().LayDanhSachLop(); mon.DisplayMember = "TENMH"; mon.ValueMember = "MAMH"; mon.DataSource = new MonHocBLL().LayDanhSachMonHoc(); }); RefreshRows(); };
        }
        private static void Add(FlowLayoutPanel p, string label, Control control, int width) { p.Controls.Add(new Label { Text = label, AutoSize = true, Padding = new Padding(0, 7, 0, 0) }); control.Width = width; p.Controls.Add(control); }
        private static Button Button(string text, EventHandler handler) { Button b = new Button { Text = text, AutoSize = true, BackColor = Color.FromArgb(37, 99, 235), ForeColor = Color.White, FlatStyle = FlatStyle.Flat }; b.FlatAppearance.BorderSize = 0; b.Click += handler; return b; }
        private void Run(Action action) { try { action(); } catch (Exception ex) { MessageBox.Show(ex.Message, "Chuẩn bị thi"); } }
        private void RefreshRows() { Run(delegate { grid.DataSource = service.DanhSachDangKy(); }); }
        private void Check() { Run(delegate { var row = service.KiemTra(Convert.ToString(mon.SelectedValue).Trim(), level.Text, (short)count.Value).Rows[0]; MessageBox.Show(string.Format("Cùng trình độ: {0}; thấp hơn: {1}; đủ: {2}", row["SO_CAU_CHINH"], row["SO_CAU_THAP"], Convert.ToBoolean(row["HOP_LE"]) ? "Có" : "Không")); }); }
        private void Save() { Run(delegate { service.DangKy(Convert.ToString(lop.SelectedValue).Trim(), Convert.ToString(mon.SelectedValue).Trim(), level.Text, (short)lan.Value, (short)count.Value, date.Value, (short)minutes.Value); RefreshRows(); MessageBox.Show("Đã đăng ký."); }); }
    }
}
