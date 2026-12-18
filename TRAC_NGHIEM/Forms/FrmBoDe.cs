using System;
using System.Data;
using System.Drawing;
using System.Windows.Forms;
using TRAC_NGHIEM.BLL;

namespace TRAC_NGHIEM.Forms
{
    public class FrmBoDe : Form
    {
        private readonly NghiepVuThiBLL service = new NghiepVuThiBLL();
        private readonly DataGridView grid = new DataGridView();
        private readonly TextBox text = new TextBox(), a = new TextBox(), b = new TextBox(), c = new TextBox(), d = new TextBox(), search = new TextBox();
        private readonly ComboBox mon = new ComboBox(), level = new ComboBox(), answer = new ComboBox();
        private int? id;
        public FrmBoDe()
        {
            Text = "Ngân hàng câu hỏi"; BackColor = Color.FromArgb(241, 245, 249); Font = new Font("Segoe UI", 10F); Padding = new Padding(4); AutoScroll = true;
            FlowLayoutPanel bar = new FlowLayoutPanel { Dock = DockStyle.Top, Height = 148, AutoScroll = true, BackColor = Color.White, Padding = new Padding(8, 6, 8, 6) };
            mon.DropDownStyle = level.DropDownStyle = answer.DropDownStyle = ComboBoxStyle.DropDownList;
            mon.DropDownWidth = 240;
            level.Items.AddRange(new object[] { "A", "B", "C" }); answer.Items.AddRange(new object[] { "A", "B", "C", "D" }); level.SelectedIndex = answer.SelectedIndex = -1;
            Add(bar, "Môn học:", mon, 175); Add(bar, "Trình độ:", level, 60); Add(bar, "Nội dung:", text, 310);
            Add(bar, "A:", a, 175); Add(bar, "B:", b, 175); Add(bar, "C:", c, 175); Add(bar, "D:", d, 175); Add(bar, "Đáp án:", answer, 60); Add(bar, "Tìm nội dung:", search, 175);
            Button find = Button("Tìm / tải lại", Color.FromArgb(37, 99, 235), delegate { LoadRows(); }); Button save = Button("Lưu", Color.FromArgb(22, 163, 74), delegate { Save(); });
            Button clear = Button("Hủy / thêm", Color.FromArgb(100, 116, 139), delegate { ClearFields(); }); Button delete = Button("Xóa", Color.FromArgb(220, 38, 38), delegate { Delete(); });
            bar.Controls.Add(find); bar.Controls.Add(save); bar.Controls.Add(clear); bar.Controls.Add(delete);
            grid.Dock = DockStyle.Fill; grid.BackgroundColor = Color.White; grid.ReadOnly = true; grid.AllowUserToAddRows = false; grid.RowHeadersVisible = false; grid.ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.EnableResizing; grid.ColumnHeadersHeight = 34; grid.SelectionMode = DataGridViewSelectionMode.FullRowSelect; grid.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.DisplayedCells;
            grid.DataBindingComplete += delegate { ClearGridSelection(); };
            grid.CellClick += delegate (object s, DataGridViewCellEventArgs e) { if (e.RowIndex >= 0) SelectRow(grid.Rows[e.RowIndex]); };
            Controls.Add(grid); Controls.Add(bar);
            Load += delegate
            {
                Run(delegate { mon.DisplayMember = "TENMH"; mon.ValueMember = "MAMH"; mon.DataSource = new MonHocBLL().LayDanhSachMonHoc(); });
                LoadRows();
                ClearFields();
                if (IsHandleCreated) BeginInvoke(new Action(ClearGridSelection));
            };
        }
        private static void Add(FlowLayoutPanel p, string label, Control control, int width) { p.Controls.Add(new Label { Text = label, UseMnemonic = false, AutoSize = true, Padding = new Padding(2, 7, 0, 0) }); control.Width = width; control.Margin = new Padding(2, 4, 8, 4); p.Controls.Add(control); }
        private static Button Button(string text, Color backColor, EventHandler handler) { Button b = new Button { Text = text, UseMnemonic = false, AutoSize = true, Height = 32, Padding = new Padding(8, 0, 8, 0), Margin = new Padding(3, 3, 4, 3), BackColor = backColor, ForeColor = Color.White, FlatStyle = FlatStyle.Flat, Font = new Font("Segoe UI", 9.25F, FontStyle.Bold), Cursor = Cursors.Hand }; b.FlatAppearance.BorderSize = 0; b.Click += handler; return b; }
        private void Run(Action action) { try { action(); } catch (Exception ex) { MessageBox.Show(ex.Message, "Nghiệp vụ thi"); } }
        private void ClearGridSelection() { grid.ClearSelection(); if (grid.CurrentCell != null) grid.CurrentCell = null; }
        private void LoadRows() { Run(delegate { grid.DataSource = service.DanhSachCauHoi(null, null, string.IsNullOrWhiteSpace(search.Text) ? null : search.Text.Trim()); ClearFields(); }); }
        private void SelectRow(DataGridViewRow gridRow)
        {
            if (gridRow == null || gridRow.DataBoundItem == null) return;
            DataRowView row = (DataRowView)gridRow.DataBoundItem; id = Convert.ToInt32(row["CAUHOI"]);
            mon.SelectedValue = Convert.ToString(row["MAMH"]).Trim(); level.SelectedItem = Convert.ToString(row["TRINHDO"]).Trim(); text.Text = Convert.ToString(row["NOIDUNG"]);
            a.Text = Convert.ToString(row["A"]); b.Text = Convert.ToString(row["B"]); c.Text = Convert.ToString(row["C"]); d.Text = Convert.ToString(row["D"]); answer.SelectedItem = Convert.ToString(row["DAP_AN"]).Trim();
        }
        private void ClearFields() { id = null; mon.SelectedIndex = -1; mon.SelectedIndex = -1; level.SelectedIndex = -1; answer.SelectedIndex = -1; text.Clear(); a.Clear(); b.Clear(); c.Clear(); d.Clear(); ClearGridSelection(); }
        private void Save() { Run(delegate { service.LuuCauHoi(id, Convert.ToString(mon.SelectedValue).Trim(), level.Text, text.Text, a.Text, b.Text, c.Text, d.Text, answer.Text); LoadRows(); }); }
        private void Delete() { if (!id.HasValue || MessageBox.Show("Xóa câu hỏi đang chọn?", "Xác nhận", MessageBoxButtons.YesNo) != DialogResult.Yes) return; Run(delegate { service.XoaCauHoi(id.Value); LoadRows(); }); }
    }
}
