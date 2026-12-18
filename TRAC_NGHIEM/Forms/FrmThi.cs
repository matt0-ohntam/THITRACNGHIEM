using System;
using System.Data;
using System.Diagnostics;
using System.Drawing;
using System.Windows.Forms;
using TRAC_NGHIEM.BLL;
using TRAC_NGHIEM.Helpers;

namespace TRAC_NGHIEM.Forms
{
    public class FrmThi : Form
    {
        private readonly NghiepVuThiBLL service = new NghiepVuThiBLL();
        private readonly DataGridView schedule = new DataGridView();
        private readonly Label header = new Label(), clock = new Label(), question = new Label();
        private readonly RadioButton[] options = new RadioButton[4];
        private readonly Button start = new Button(), prev = new Button(), next = new Button(), submit = new Button(), clear = new Button();
        private readonly Timer timer = new Timer();
        private readonly Label saveStatus = new Label { AutoSize = true, ForeColor = Color.Firebrick };
        private readonly Stopwatch elapsed = new Stopwatch();
        private DataTable paper; private int index; private string mon; private short lan; private TimeSpan remaining; private bool active, loading;
        public FrmThi()
        {
            Text = "Thi trắc nghiệm"; BackColor = Color.FromArgb(241, 245, 249); Font = new Font("Segoe UI", 10F); Padding = new Padding(4);
            header.Dock = DockStyle.Top; header.Height = 42; header.BackColor = Color.White; header.Padding = new Padding(12, 0, 12, 0); header.TextAlign = ContentAlignment.MiddleLeft; header.Font = new Font("Segoe UI", 10F, FontStyle.Bold); header.UseMnemonic = false; header.AutoEllipsis = true; header.Text = "Sinh viên: " + SessionManager.CurrentUser.HoTen + " | Lớp: " + SessionManager.CurrentUser.MaLop + " - " + SessionManager.CurrentUser.TenLop;
            schedule.Dock = DockStyle.Top; schedule.Height = 148; schedule.BackgroundColor = Color.White; schedule.ReadOnly = true; schedule.AllowUserToAddRows = false; schedule.RowHeadersVisible = false; schedule.ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.EnableResizing; schedule.ColumnHeadersHeight = 34; schedule.SelectionMode = DataGridViewSelectionMode.FullRowSelect; schedule.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
            FlowLayoutPanel actions = new FlowLayoutPanel { Dock = DockStyle.Top, Height = 82, BackColor = Color.White, Padding = new Padding(8, 6, 8, 6), AutoScroll = true, WrapContents = true };
            Setup(start, "Bắt đầu thi", Color.FromArgb(22, 163, 74), delegate { StartExam(); }); Setup(prev, "Câu trước", Color.FromArgb(37, 99, 235), delegate { MoveQuestion(-1); }); Setup(next, "Câu sau", Color.FromArgb(37, 99, 235), delegate { MoveQuestion(1); }); Setup(clear, "Bỏ chọn", Color.FromArgb(100, 116, 139), delegate { SaveChoice(null); }); Setup(submit, "Nộp bài", Color.FromArgb(185, 28, 28), delegate { Submit(false); });
            clock.Margin = new Padding(8, 8, 8, 4); clock.Font = new Font("Segoe UI", 10F, FontStyle.Bold); saveStatus.Margin = new Padding(8, 8, 8, 4);
            actions.Controls.AddRange(new Control[] { start, prev, next, clear, submit, clock, saveStatus }); clock.AutoSize = true;
            FlowLayoutPanel content = new FlowLayoutPanel { Dock = DockStyle.Fill, BackColor = Color.White, Padding = new Padding(14), FlowDirection = FlowDirection.TopDown, WrapContents = false, AutoScroll = true };
            question.AutoSize = true; question.UseMnemonic = false; question.Font = new Font("Segoe UI", 10.5F, FontStyle.Bold); question.Margin = new Padding(0, 0, 0, 10); question.MaximumSize = new Size(850, 0); content.Controls.Add(question);
            content.Resize += delegate { int width = Math.Max(100, content.ClientSize.Width - 40); question.MaximumSize = new Size(width, 0); foreach (RadioButton option in options) if (option != null) option.MaximumSize = new Size(width, 0); };
            for (int i = 0; i < 4; i++) { int j = i; options[i] = new RadioButton { AutoSize = true, UseMnemonic = false, Margin = new Padding(4, 4, 4, 6), MaximumSize = new Size(850, 0) }; options[i].CheckedChanged += delegate { if (!loading && options[j].Checked) SaveChoice(((char)('A' + j)).ToString()); }; content.Controls.Add(options[i]); }
            Controls.Add(content); Controls.Add(actions); Controls.Add(schedule); Controls.Add(header);
            timer.Interval = 1000; timer.Tick += delegate { TickClock(); }; Load += delegate { Run(delegate { schedule.DataSource = service.LichThi(); }); }; FormClosing += ClosingExam; FormClosed += delegate { timer.Stop(); timer.Dispose(); }; SetActive(false);
        }
        private static void Setup(Button b, string label, Color backColor, EventHandler handler) { b.Text = label; b.UseMnemonic = false; b.AutoSize = true; b.Height = 33; b.Padding = new Padding(10, 0, 10, 0); b.Margin = new Padding(0, 2, 6, 2); b.BackColor = backColor; b.ForeColor = Color.White; b.FlatStyle = FlatStyle.Flat; b.Font = new Font("Segoe UI", 9.25F, FontStyle.Bold); b.Cursor = Cursors.Hand; b.FlatAppearance.BorderSize = 0; b.Click += handler; }
        private void Run(Action action) { try { action(); } catch (Exception ex) { MessageBox.Show(ex.Message, "Thi trắc nghiệm"); } }
        private void SetActive(bool value)
        {
            active = value;
            schedule.Enabled = !value;
            start.Visible = start.Enabled = !value;
            prev.Visible = next.Visible = clear.Visible = submit.Visible = value;
            prev.Enabled = next.Enabled = clear.Enabled = submit.Enabled = value;
            clock.Visible = saveStatus.Visible = value;
            foreach (RadioButton option in options) option.Visible = option.Enabled = value;
            if (value) question.ForeColor = Color.FromArgb(30, 41, 59);
            else
            {
                question.ForeColor = Color.FromArgb(100, 116, 139);
                if (string.IsNullOrEmpty(question.Text)) question.Text = "Chọn lịch thi ở bảng trên rồi bấm \"Bắt đầu thi\".";
            }
        }
        protected override void Dispose(bool disposing) { if (disposing) timer.Dispose(); base.Dispose(disposing); }
        private void StartExam()
        {
            if (schedule.CurrentRow == null || schedule.CurrentRow.DataBoundItem == null)
            {
                MessageBox.Show("Vui lòng chọn một lịch thi trong danh sách.", "Thi trắc nghiệm", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }
            Run(delegate {
                DataRowView selected = (DataRowView)schedule.CurrentRow.DataBoundItem; mon = Convert.ToString(selected["MAMH"]).Trim(); lan = Convert.ToInt16(selected["LAN"]);
                DataSet data = service.BatDau(mon, lan, false); DataRow meta = data.Tables[0].Rows[0];
                if (Convert.ToBoolean(meta["DANOP"]))
                {
                    string tenMon = Convert.ToString(selected["TENMH"]).Trim();
                    MessageBox.Show(string.Format("Bạn đã hoàn thành bài thi môn {0} (Lần {1}) rồi, không thể thi lại lượt này.\nĐiểm đã ghi nhận: {2}", tenMon, lan, meta["DIEM"]), "Thông báo", MessageBoxButtons.OK, MessageBoxIcon.Information);
                    return;
                }
                paper = data.Tables[1]; saveStatus.Text = "Đã đồng bộ"; index = 0; remaining = Convert.ToDateTime(meta["HANCHOT"]) - Convert.ToDateTime(meta["GIO_SERVER"]); elapsed.Restart(); SetActive(true); ShowQuestion(); timer.Start(); TickClock();
            });
        }
        private void ShowQuestion()
        {
            if (!active || paper == null || paper.Rows.Count == 0) return;
            DataRow r = paper.Rows[index]; question.Text = string.Format("Câu {0}/{1} (#{2}): {3}", index + 1, paper.Rows.Count, r["CAUHOI"], r["NOIDUNG"]);
            loading = true; string selected = Convert.ToString(r["DA_CHON"]).Trim();
            for (int i = 0; i < 4; i++) { string key = ((char)('A' + i)).ToString(); options[i].Text = key + ". " + r[key]; options[i].Checked = selected == key; }
            loading = false;
            prev.Enabled = index > 0;
            next.Enabled = index < paper.Rows.Count - 1;
        }
        private void SaveChoice(string value)
        {
            if (!active) return;
            try { DataRow r = paper.Rows[index]; DataRow status = service.LuuDapAn(mon, lan, Convert.ToInt32(r["CAUHOI"]), value).Rows[0]; if (Convert.ToBoolean(status["DANOP"])) { Finished(status["DIEM"]); return; } r["DA_CHON"] = (object)value ?? DBNull.Value; saveStatus.Text = "Đã lưu"; ShowQuestion(); }
            catch (Exception ex) { ShowQuestion(); saveStatus.Text = "Chưa xác nhận lưu: hãy tiếp tục lại để đồng bộ"; MessageBox.Show(ex.Message + "\nLựa chọn vừa thay đổi chưa được xác nhận lưu. Đáp án hiển thị là trạng thái đã xác nhận; hãy tiếp tục lại để đồng bộ với máy chủ.", "Chưa xác nhận lưu"); }
        }
        private void MoveQuestion(int delta) { if (active) { index = Math.Max(0, Math.Min(paper.Rows.Count - 1, index + delta)); ShowQuestion(); } }
        private void TickClock() { if (!active) return; TimeSpan left = remaining - elapsed.Elapsed; clock.Text = "Còn " + (left > TimeSpan.Zero ? left.ToString(@"hh\:mm\:ss") : "00:00:00"); if (left <= TimeSpan.Zero) Submit(true); }
        private void Submit(bool timeout)
        {
            if (!active || (!timeout && MessageBox.Show("Nộp bài?", "Xác nhận", MessageBoxButtons.YesNo) != DialogResult.Yes)) return;
            try { DataRow result = service.NopBai(mon, lan).Rows[0]; Finished(result["DIEM"]); }
            catch (Exception ex) { timer.Stop(); MessageBox.Show(ex.Message + "\nBài vẫn được lưu trên máy chủ. Hãy tiếp tục hoặc nộp lại."); SetActive(false); }
        }
        private void Finished(object score)
        {
            timer.Stop();
            question.Text = string.Format("Bạn đã hoàn thành bài thi. Điểm ghi nhận: {0}", score);
            SetActive(false);
            MessageBox.Show(string.Format("Nộp bài thành công!\nĐiểm của bạn: {0}", score), "Kết quả bài thi", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }
        private void ClosingExam(object sender, FormClosingEventArgs e) { if (active && MessageBox.Show("Bài đang làm. Đóng để tiếp tục sau? Đồng hồ vẫn chạy trên máy chủ.", "Xác nhận", MessageBoxButtons.YesNo) != DialogResult.Yes) e.Cancel = true; }
    }
}
