using System;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Windows.Forms;
using TRAC_NGHIEM.BLL;
using TRAC_NGHIEM.DAL;

namespace TRAC_NGHIEM.Forms
{
    public class FrmDangKyThi : Form
    {
        private readonly NghiepVuThiBLL service = new NghiepVuThiBLL();
        private readonly ComboBox lop = new ComboBox(), mon = new ComboBox(), level = new ComboBox();
        private readonly NumericUpDown lan = new NumericUpDown(), count = new NumericUpDown(), minutes = new NumericUpDown();
        private readonly DateTimePicker date = new DateTimePicker();
        private readonly DataGridView grid = new DataGridView();
        private Button saveBtn;
        public FrmDangKyThi()
        {
            Text = "Chuẩn bị thi"; BackColor = Color.FromArgb(241, 245, 249); Font = new Font("Segoe UI", 10F); Padding = new Padding(4);
            FlowLayoutPanel bar = new FlowLayoutPanel { Dock = DockStyle.Top, Height = 104, AutoScroll = true, BackColor = Color.White, Padding = new Padding(8, 6, 8, 6) };
            lop.DropDownStyle = mon.DropDownStyle = level.DropDownStyle = ComboBoxStyle.DropDownList;
            lop.DropDownWidth = 240; mon.DropDownWidth = 240;
            level.Items.AddRange(new object[] { "A", "B", "C" }); level.SelectedIndex = -1;
            lan.Minimum = 1; lan.Maximum = 2; count.Minimum = 10; count.Maximum = 100; minutes.Minimum = 5; minutes.Maximum = 60;
            date.Format = DateTimePickerFormat.Custom; date.CustomFormat = "dd/MM/yyyy HH:mm"; date.Width = 165; date.Value = DateTime.Now.AddMinutes(5);
            Add(bar, "Lớp:", lop, 175); Add(bar, "Môn học:", mon, 175); Add(bar, "Trình độ:", level, 58); Add(bar, "Lần:", lan, 52); Add(bar, "Số câu:", count, 62); Add(bar, "Phút:", minutes, 58); Add(bar, "Ngày giờ:", date, 165);
            saveBtn = Button("Đăng ký", Color.FromArgb(22, 163, 74), delegate { Save(); });
            bar.Controls.Add(Button("Kiểm tra số câu", Color.FromArgb(37, 99, 235), delegate { Check(); })); bar.Controls.Add(saveBtn); bar.Controls.Add(Button("Nhập mới / làm mới", Color.FromArgb(100, 116, 139), delegate { RefreshRows(); }));
            grid.Dock = DockStyle.Fill; grid.BackgroundColor = Color.White; grid.ReadOnly = true; grid.AllowUserToAddRows = false; grid.RowHeadersVisible = false; grid.ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.EnableResizing; grid.ColumnHeadersHeight = 34; grid.SelectionMode = DataGridViewSelectionMode.FullRowSelect; grid.MultiSelect = false; grid.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
            grid.DataBindingComplete += delegate { ClearGridSelection(); };
            grid.CellClick += delegate (object s, DataGridViewCellEventArgs e) { if (e.RowIndex >= 0) SelectRow(grid.Rows[e.RowIndex]); };
            Controls.Add(grid); Controls.Add(bar);
            Load += delegate
            {
                Run(delegate { lop.DisplayMember = "TENLOP"; lop.ValueMember = "MALOP"; lop.DataSource = new LopBLL().LayDanhSachLop(); mon.DisplayMember = "TENMH"; mon.ValueMember = "MAMH"; mon.DataSource = new MonHocBLL().LayDanhSachMonHoc(); });
                RefreshRows();
                if (IsHandleCreated) BeginInvoke(new Action(ClearInputs));
            };
        }
        private static void Add(FlowLayoutPanel p, string label, Control control, int width) { p.Controls.Add(new Label { Text = label, UseMnemonic = false, AutoSize = true, Padding = new Padding(2, 7, 0, 0) }); control.Width = width; control.Margin = new Padding(2, 4, 8, 4); p.Controls.Add(control); }
        private static Button Button(string text, Color backColor, EventHandler handler) { Button b = new Button { Text = text, UseMnemonic = false, AutoSize = true, Height = 32, Padding = new Padding(10, 0, 10, 0), Margin = new Padding(3, 3, 4, 3), BackColor = backColor, ForeColor = Color.White, FlatStyle = FlatStyle.Flat, Font = new Font("Segoe UI", 9.25F, FontStyle.Bold), Cursor = Cursors.Hand }; b.FlatAppearance.BorderSize = 0; b.Click += handler; return b; }
        private static void SetNumeric(NumericUpDown control, object raw) { decimal val = Convert.ToDecimal(raw); if (val < control.Minimum) val = control.Minimum; if (val > control.Maximum) val = control.Maximum; control.Value = val; control.Text = val.ToString(); }
        private static void ClearCombo(ComboBox cb) { cb.SelectedIndex = -1; cb.SelectedIndex = -1; }
        private void SetRegisterEnabled(bool enabled)
        {
            if (saveBtn == null) return;
            saveBtn.Enabled = enabled;
            saveBtn.BackColor = enabled ? Color.FromArgb(22, 163, 74) : Color.FromArgb(148, 163, 184);
            saveBtn.Cursor = enabled ? Cursors.Hand : Cursors.Default;
        }
        private void ClearGridSelection() { grid.ClearSelection(); if (grid.CurrentCell != null) grid.CurrentCell = null; }
        private void ClearInputs() { ClearCombo(lop); ClearCombo(mon); level.SelectedIndex = -1; lan.Text = string.Empty; count.Text = string.Empty; minutes.Text = string.Empty; date.Value = DateTime.Now.AddMinutes(5); ClearGridSelection(); SetRegisterEnabled(true); }
        private void SelectRow(DataGridViewRow gridRow)
        {
            if (gridRow == null || gridRow.DataBoundItem == null) return;
            DataRowView row = (DataRowView)gridRow.DataBoundItem;
            lop.SelectedValue = Convert.ToString(row["MALOP"]).Trim();
            mon.SelectedValue = Convert.ToString(row["MAMH"]).Trim();
            level.SelectedItem = Convert.ToString(row["TRINHDO"]).Trim();
            SetNumeric(lan, row["LAN"]);
            SetNumeric(count, row["SOCAUTHI"]);
            SetNumeric(minutes, row["THOIGIAN"]);
            if (row["NGAYTHI"] != DBNull.Value)
            {
                DateTime ngay = Convert.ToDateTime(row["NGAYTHI"]);
                if (ngay >= date.MinDate && ngay <= date.MaxDate) date.Value = ngay;
            }
            SetRegisterEnabled(false);
        }
        private void Run(Action action)
        {
            try { action(); }
            catch (SqlException sqlEx)
            {
                string err = (sqlEx.Number == 2627 || sqlEx.Number == 2601)
                    ? (lop.SelectedIndex >= 0 && mon.SelectedIndex >= 0
                        ? string.Format("Lớp {0} đã có lịch thi môn {1} (lần {2}) rồi.", lop.Text, mon.Text, (short)lan.Value)
                        : "Lịch thi của lớp, môn học và lần thi này đã tồn tại.")
                    : DatabaseConnection.FormatSqlExceptionMessage(sqlEx);
                MessageBox.Show(err, "Chuẩn bị thi", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
            catch (Exception ex) { MessageBox.Show(ex.Message, "Chuẩn bị thi"); }
        }
        private void RefreshRows() { Run(delegate { grid.DataSource = service.DanhSachDangKy(); ClearInputs(); }); }
        private void Check()
        {
            Run(delegate
            {
                if (mon.SelectedValue == null || level.SelectedIndex < 0 || string.IsNullOrWhiteSpace(count.Text))
                {
                    MessageBox.Show("Vui lòng chọn Môn học, Trình độ và nhập Số câu.", "Kiểm tra ngân hàng đề", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }

                string maMon = Convert.ToString(mon.SelectedValue).Trim();
                string trinhDo = level.Text;
                short soCau = (short)count.Value;

                var row = service.KiemTra(maMon, trinhDo, soCau).Rows[0];
                int chinh = Convert.ToInt32(row["SO_CAU_CHINH"]);
                int thap = Convert.ToInt32(row["SO_CAU_THAP"]);
                bool hopLe = Convert.ToBoolean(row["HOP_LE"]);

                int canChinh = (int)Math.Ceiling(soCau * 0.7m);
                int canThap = soCau - canChinh;
                string mucThap = trinhDo == "A" ? "B/C" : "C";

                string msg;
                if (trinhDo == "C")
                    msg = string.Format("Cùng trình độ C: {0} / {1} câu (cần 100%)\nKết quả: {2}", chinh, soCau, hopLe ? "ĐỦ ĐỀ" : "KHÔNG ĐỦ ĐỀ");
                else if (hopLe && chinh >= soCau)
                    msg = string.Format("Cùng trình độ {0}: {1} / {2} câu\nThấp hơn ({3}): {4} câu\nKết quả: ĐỦ ĐỀ (100% trình độ {0})", trinhDo, chinh, soCau, mucThap, thap);
                else
                    msg = string.Format("Cùng trình độ {0}: {1} / {2} câu (tối thiểu 70%)\nThấp hơn ({3}): {4} / {5} câu (bù 30%)\nKết quả: {6}", trinhDo, chinh, canChinh, mucThap, thap, canThap, hopLe ? "ĐỦ ĐỀ (quy tắc 7/3)" : "KHÔNG ĐỦ ĐỀ");

                MessageBox.Show(msg, "Kiểm tra ngân hàng đề", MessageBoxButtons.OK, hopLe ? MessageBoxIcon.Information : MessageBoxIcon.Warning);
            });
        }
        private void Save()
        {
            Run(delegate
            {
                if (lop.SelectedValue == null || mon.SelectedValue == null || level.SelectedIndex < 0 || string.IsNullOrWhiteSpace(lan.Text) || string.IsNullOrWhiteSpace(count.Text) || string.IsNullOrWhiteSpace(minutes.Text))
                {
                    MessageBox.Show("Vui lòng nhập đầy đủ Lớp, Môn học, Trình độ, Lần, Số câu và Phút.", "Chuẩn bị thi", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }
                if (date.Value < DateTime.Now)
                {
                    MessageBox.Show("Ngày giờ thi phải lớn hơn thời điểm hiện tại.", "Chuẩn bị thi", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }

                service.DangKy(Convert.ToString(lop.SelectedValue).Trim(), Convert.ToString(mon.SelectedValue).Trim(), level.Text, (short)lan.Value, (short)count.Value, date.Value, (short)minutes.Value);
                RefreshRows();
                MessageBox.Show("Đã đăng ký.");
            });
        }
    }
}
