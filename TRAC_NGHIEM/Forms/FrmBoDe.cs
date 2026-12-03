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
            FlowLayoutPanel bar = new FlowLayoutPanel { Dock = DockStyle.Top, Height = 190, AutoScroll = true };
            mon.DropDownStyle = level.DropDownStyle = answer.DropDownStyle = ComboBoxStyle.DropDownList;
            level.Items.AddRange(new object[] { "A", "B", "C" }); answer.Items.AddRange(new object[] { "A", "B", "C", "D" }); level.SelectedIndex = answer.SelectedIndex = 0;
            Add(bar, "Mã môn", mon, 90); Add(bar, "Trình độ", level, 60); Add(bar, "Nội dung", text, 300);
            Add(bar, "A", a, 180); Add(bar, "B", b, 180); Add(bar, "C", c, 180); Add(bar, "D", d, 180); Add(bar, "Đáp án", answer, 60); Add(bar, "Tìm nội dung", search, 180);
            Button find = Button("Tìm / tải lại", delegate { LoadRows(); }); Button save = Button("Lưu", delegate { Save(); });
            Button clear = Button("Hủy / thêm", delegate { ClearFields(); }); Button delete = Button("Xóa", delegate { Delete(); });
            bar.Controls.Add(find); bar.Controls.Add(save); bar.Controls.Add(clear); bar.Controls.Add(delete);
            grid.Dock = DockStyle.Fill; grid.ReadOnly = true; grid.AllowUserToAddRows = false; grid.SelectionMode = DataGridViewSelectionMode.FullRowSelect; grid.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.DisplayedCells;
            grid.SelectionChanged += delegate { SelectRow(); }; Controls.Add(grid); Controls.Add(bar);
            Load += delegate { Run(delegate { mon.DisplayMember = "TENMH"; mon.ValueMember = "MAMH"; mon.DataSource = new MonHocBLL().LayDanhSachMonHoc(); }); LoadRows(); };
        }
        private static void Add(FlowLayoutPanel p, string label, Control control, int width) { p.Controls.Add(new Label { Text = label, AutoSize = true, Padding = new Padding(0, 7, 0, 0) }); control.Width = width; p.Controls.Add(control); }
        private static Button Button(string text, EventHandler handler) { Button b = new Button { Text = text, AutoSize = true, BackColor = Color.FromArgb(37, 99, 235), ForeColor = Color.White, FlatStyle = FlatStyle.Flat }; b.FlatAppearance.BorderSize = 0; b.Click += handler; return b; }
        private void Run(Action action) { try { action(); } catch (Exception ex) { MessageBox.Show(ex.Message, "Nghiệp vụ thi"); } }
        private void LoadRows() { Run(delegate { grid.DataSource = service.DanhSachCauHoi(null, null, string.IsNullOrWhiteSpace(search.Text) ? null : search.Text.Trim()); }); }
        private void SelectRow()
        {
            if (grid.CurrentRow == null || grid.CurrentRow.DataBoundItem == null) return;
            DataRowView row = (DataRowView)grid.CurrentRow.DataBoundItem; id = Convert.ToInt32(row["CAUHOI"]);
            mon.SelectedValue = row["MAMH"]; level.SelectedItem = Convert.ToString(row["TRINHDO"]).Trim(); text.Text = Convert.ToString(row["NOIDUNG"]);
            a.Text = Convert.ToString(row["A"]); b.Text = Convert.ToString(row["B"]); c.Text = Convert.ToString(row["C"]); d.Text = Convert.ToString(row["D"]); answer.SelectedItem = Convert.ToString(row["DAP_AN"]).Trim();
        }
        private void ClearFields() { id = null; mon.SelectedIndex = -1; text.Clear(); a.Clear(); b.Clear(); c.Clear(); d.Clear(); level.SelectedIndex = answer.SelectedIndex = 0; grid.ClearSelection(); }
        private void Save() { Run(delegate { service.LuuCauHoi(id, Convert.ToString(mon.SelectedValue).Trim(), level.Text, text.Text, a.Text, b.Text, c.Text, d.Text, answer.Text); LoadRows(); ClearFields(); }); }
        private void Delete() { if (!id.HasValue || MessageBox.Show("Xóa câu hỏi đang chọn?", "Xác nhận", MessageBoxButtons.YesNo) != DialogResult.Yes) return; Run(delegate { service.XoaCauHoi(id.Value); LoadRows(); ClearFields(); }); }
    }
}
