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
        private readonly CheckBox reuse = new CheckBox { Text = "Dùng lại đề lần 1 (chỉ lần 2)", AutoSize = true };
        private readonly Label saveStatus = new Label { AutoSize = true, ForeColor = Color.Firebrick };
        private readonly Stopwatch elapsed = new Stopwatch();
        private DataTable paper; private int index; private string mon; private short lan; private TimeSpan remaining; private bool active, loading;
        public FrmThi()
        {
            Text = "Thi trắc nghiệm"; BackColor = Color.FromArgb(241, 245, 249); Font = new Font("Segoe UI", 10F); Padding = new Padding(4);
            header.Dock = DockStyle.Top; header.Height = 55; header.AutoEllipsis = true; header.Text = "Sinh viên: " + SessionManager.CurrentUser.HoTen + " | Lớp: " + SessionManager.CurrentUser.MaLop + " - " + SessionManager.CurrentUser.TenLop;
            schedule.Dock = DockStyle.Top; schedule.Height = 150; schedule.ReadOnly = true; schedule.AllowUserToAddRows = false; schedule.SelectionMode = DataGridViewSelectionMode.FullRowSelect; schedule.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.DisplayedCells;
            FlowLayoutPanel actions = new FlowLayoutPanel { Dock = DockStyle.Top, Height = 100, AutoScroll = true, WrapContents = true };
            Setup(start, "Bắt đầu / tiếp tục", delegate { StartExam(); }); Setup(prev, "Câu trước", delegate { MoveQuestion(-1); }); Setup(next, "Câu sau", delegate { MoveQuestion(1); }); Setup(clear, "Bỏ chọn", delegate { SaveChoice(null); }); Setup(submit, "Nộp bài", delegate { Submit(false); });
            actions.Controls.AddRange(new Control[] { start, prev, next, clear, submit, reuse, clock, saveStatus }); clock.AutoSize = true;
            FlowLayoutPanel content = new FlowLayoutPanel { Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false, AutoScroll = true };
            question.AutoSize = true; question.MaximumSize = new Size(850, 0); content.Controls.Add(question);
            content.Resize += delegate { int width = Math.Max(100, content.ClientSize.Width - 40); question.MaximumSize = new Size(width, 0); foreach (RadioButton option in options) if (option != null) option.MaximumSize = new Size(width, 0); };
            for (int i = 0; i < 4; i++) { int j = i; options[i] = new RadioButton { AutoSize = true, MaximumSize = new Size(850, 0) }; options[i].CheckedChanged += delegate { if (!loading && options[j].Checked) SaveChoice(((char)('A' + j)).ToString()); }; content.Controls.Add(options[i]); }
            Controls.Add(content); Controls.Add(actions); Controls.Add(schedule); Controls.Add(header);
            timer.Interval = 1000; timer.Tick += delegate { TickClock(); }; Load += delegate { Run(delegate { schedule.DataSource = service.LichThi(); }); }; FormClosing += ClosingExam; FormClosed += delegate { timer.Stop(); timer.Dispose(); }; SetActive(false);
        }
        private static void Setup(Button b, string label, EventHandler handler) { b.Text = label; b.AutoSize = true; b.BackColor = Color.FromArgb(37, 99, 235); b.ForeColor = Color.White; b.FlatStyle = FlatStyle.Flat; b.FlatAppearance.BorderSize = 0; b.Click += handler; }
        private void Run(Action action) { try { action(); } catch (Exception ex) { MessageBox.Show(ex.Message, "Thi trắc nghiệm"); } }
        private void SetActive(bool value) { active = value; schedule.Enabled = !value; start.Enabled = reuse.Enabled = !value; prev.Enabled = next.Enabled = clear.Enabled = submit.Enabled = value; foreach (RadioButton option in options) option.Enabled = value; }
        protected override void Dispose(bool disposing) { if (disposing) timer.Dispose(); base.Dispose(disposing); }
        private void StartExam()
        {
            if (schedule.CurrentRow == null || schedule.CurrentRow.DataBoundItem == null) return;
            Run(delegate {
                DataRowView selected = (DataRowView)schedule.CurrentRow.DataBoundItem; mon = Convert.ToString(selected["MAMH"]).Trim(); lan = Convert.ToInt16(selected["LAN"]);
                DataSet data = service.BatDau(mon, lan, reuse.Checked); DataRow meta = data.Tables[0].Rows[0];
                if (Convert.ToBoolean(meta["DANOP"])) { MessageBox.Show("Điểm: " + meta["DIEM"]); return; }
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
        private void Finished(object score) { timer.Stop(); SetActive(false); question.Text = "Đã nộp bài."; MessageBox.Show("Điểm: " + score); }
        private void ClosingExam(object sender, FormClosingEventArgs e) { if (active && MessageBox.Show("Bài đang làm. Đóng để tiếp tục sau? Đồng hồ vẫn chạy trên máy chủ.", "Xác nhận", MessageBoxButtons.YesNo) != DialogResult.Yes) e.Cancel = true; }
    }
}
