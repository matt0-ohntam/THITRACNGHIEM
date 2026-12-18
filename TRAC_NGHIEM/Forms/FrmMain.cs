using System;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.IO;
using System.Windows.Forms;
using TRAC_NGHIEM.BLL;
using TRAC_NGHIEM.DAL;
using TRAC_NGHIEM.Helpers;
using TRAC_NGHIEM.Models;

namespace TRAC_NGHIEM.Forms
{
    /// <summary>
    /// Giao diện chính (Main Dashboard) của Hệ thống Quản lý Thi Trắc Nghiệm PTIT.
    /// Phân quyền theo SQL Server Login & Database Role (role_GiaoVien / role_SinhVien).
    /// </summary>
    public class FrmMain : Form
    {
        private Panel pnlSidebar;
        private Panel pnlSidebarHeader;
        private Label lblAppLogo;
        private Label lblUserRoleBadge;
        private Label lblUserNameInfo;

        private Button btnTrangChu;
        private Button btnMonHoc;
        private Button btnLopSinhVien;
        private Button btnGiaoVien;
        private Button btnTaoTaiKhoan;
        private Button btnDoiMatKhau;
        private Button btnBackupRestore;
        private Button btnXemKetQua;
        private Button btnBangDiemMonHoc;
        private Button btnDangXuat;
        private Button btnBoDe, btnDangKyThi, btnThi;

        private Panel pnlTopBar;
        private Label lblCurrentPageTitle;
        private Label lblSessionDetails;

        private Panel pnlContent;
        private Form _activeChildForm;
        private Button _activeMenuButton;

        public Action<Button> OnNavigateModule;

        public FrmMain()
        {
            InitializeComponent();
            ApplyRolePermissions();
            ShowHomeDashboard();
        }

        private void InitializeComponent()
        {
            this.Text = "Hệ thống Quản lý Thi Trắc Nghiệm - Học viện Công nghệ Bưu chính Viễn thông (PTIT)";
            Rectangle workArea = Screen.PrimaryScreen != null ? Screen.PrimaryScreen.WorkingArea : new Rectangle(0, 0, 1280, 720);
            int initW = Math.Min(1280, workArea.Width);
            int initH = Math.Min(740, workArea.Height);
            this.Size = new Size(initW, initH);
            this.MinimumSize = new Size(Math.Min(1024, workArea.Width), Math.Min(640, workArea.Height));
            this.StartPosition = FormStartPosition.CenterScreen;
            this.WindowState = FormWindowState.Maximized;
            this.BackColor = Color.FromArgb(241, 245, 249);
            this.Font = new Font("Segoe UI", 10F, FontStyle.Regular);

            // 1. Sidebar bên trái
            pnlSidebar = new Panel
            {
                Dock = DockStyle.Left,
                Width = 248,
                BackColor = Color.FromArgb(15, 23, 42)
            };

            pnlSidebarHeader = new Panel
            {
                Dock = DockStyle.Top,
                Height = 132,
                BackColor = Color.FromArgb(185, 28, 28),
                Padding = new Padding(14)
            };

            lblAppLogo = new Label
            {
                Text = "PTIT EXAM SYSTEM",
                UseMnemonic = false,
                Font = new Font("Segoe UI", 13F, FontStyle.Bold),
                ForeColor = Color.White,
                Location = new Point(14, 12),
                Size = new Size(220, 26)
            };

            lblUserNameInfo = new Label
            {
                Text = "Người dùng",
                UseMnemonic = false,
                Font = new Font("Segoe UI", 9.75F, FontStyle.Bold),
                ForeColor = Color.FromArgb(254, 249, 195),
                Location = new Point(14, 44),
                Size = new Size(220, 42)
            };

            lblUserRoleBadge = new Label
            {
                Text = "VAI TRÒ",
                UseMnemonic = false,
                Font = new Font("Segoe UI", 8.5F, FontStyle.Bold),
                ForeColor = Color.White,
                BackColor = Color.FromArgb(127, 29, 29),
                TextAlign = ContentAlignment.MiddleCenter,
                Location = new Point(14, 92),
                Size = new Size(220, 26)
            };

            pnlSidebarHeader.Controls.Add(lblAppLogo);
            pnlSidebarHeader.Controls.Add(lblUserNameInfo);
            pnlSidebarHeader.Controls.Add(lblUserRoleBadge);

            btnTrangChu = CreateSidebarButton("  Trang chủ (Tổng quan)");
            btnMonHoc = CreateSidebarButton("  1. Quản lý Môn học");
            btnLopSinhVien = CreateSidebarButton("  2. Quản lý Lớp & Sinh viên");
            btnGiaoVien = CreateSidebarButton("  3. Quản lý Giáo viên");
            btnTaoTaiKhoan = CreateSidebarButton("  4. Quản lý TK Giảng viên");
            btnDoiMatKhau = CreateSidebarButton("  5. Đổi mật khẩu SQL Login");
            btnBackupRestore = CreateSidebarButton("  6. Backup & Restore CSDL");
            btnXemKetQua = CreateSidebarButton("  7b. Xem kết quả bài thi");
            btnBangDiemMonHoc = CreateSidebarButton("  8. Bảng điểm môn học");
            btnBoDe = CreateSidebarButton("  N2.1. Nhập đề");
            btnDangKyThi = CreateSidebarButton("  N2.2. Chuẩn bị thi");
            btnThi = CreateSidebarButton("  N2.3. Thi trắc nghiệm");

            Panel pnlSidebarMenu = new Panel
            {
                Dock = DockStyle.Fill,
                AutoScroll = true,
                Padding = new Padding(0, 6, 0, 6),
                BackColor = Color.FromArgb(15, 23, 42)
            };

            Button[] menuOrder = new Button[]
            {
                btnTrangChu, btnMonHoc, btnLopSinhVien, btnGiaoVien,
                btnTaoTaiKhoan, btnDoiMatKhau, btnBackupRestore,
                btnXemKetQua, btnBangDiemMonHoc, btnBoDe, btnDangKyThi, btnThi
            };
            for (int i = menuOrder.Length - 1; i >= 0; i--)
            {
                menuOrder[i].Dock = DockStyle.Top;
                pnlSidebarMenu.Controls.Add(menuOrder[i]);
            }

            btnDangXuat = new Button
            {
                Text = "  Đăng xuất phiên làm việc",
                UseMnemonic = false,
                Dock = DockStyle.Bottom,
                Height = 46,
                FlatStyle = FlatStyle.Flat,
                BackColor = Color.FromArgb(127, 29, 29),
                ForeColor = Color.White,
                Font = new Font("Segoe UI", 9.75F, FontStyle.Bold),
                TextAlign = ContentAlignment.MiddleLeft,
                Padding = new Padding(12, 0, 0, 0),
                Cursor = Cursors.Hand
            };
            btnDangXuat.FlatAppearance.BorderSize = 0;
            btnDangXuat.Click += BtnDangXuat_Click;

            pnlSidebar.Controls.Add(pnlSidebarMenu);
            pnlSidebar.Controls.Add(btnDangXuat);
            pnlSidebar.Controls.Add(pnlSidebarHeader);

            // 2. Thanh tiêu đề phía trên (Top Bar) - Dùng TableLayoutPanel để không bị che khuất ở mọi độ phân giải
            pnlTopBar = new Panel
            {
                Dock = DockStyle.Top,
                Height = 56,
                BackColor = Color.White,
                Padding = new Padding(18, 0, 18, 0)
            };

            TableLayoutPanel tblTopBar = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 2,
                RowCount = 1
            };
            tblTopBar.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100F));
            tblTopBar.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            tblTopBar.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));

            lblCurrentPageTitle = new Label
            {
                Text = "TRANG CHỦ HỆ THỐNG",
                UseMnemonic = false,
                Font = new Font("Segoe UI", 13.5F, FontStyle.Bold),
                ForeColor = Color.FromArgb(30, 41, 59),
                Dock = DockStyle.Fill,
                TextAlign = ContentAlignment.MiddleLeft,
                AutoEllipsis = true
            };

            lblSessionDetails = new Label
            {
                Text = string.Empty,
                UseMnemonic = false,
                Font = new Font("Segoe UI", 9.25F, FontStyle.Regular),
                ForeColor = Color.FromArgb(100, 116, 139),
                AutoSize = true,
                Dock = DockStyle.Fill,
                TextAlign = ContentAlignment.MiddleRight,
                Padding = new Padding(12, 0, 0, 0)
            };

            tblTopBar.Controls.Add(lblCurrentPageTitle, 0, 0);
            tblTopBar.Controls.Add(lblSessionDetails, 1, 0);
            pnlTopBar.Controls.Add(tblTopBar);

            // 3. Vùng hiển thị nội dung chính (Content Workspace)
            pnlContent = new Panel
            {
                Dock = DockStyle.Fill,
                BackColor = Color.FromArgb(241, 245, 249),
                Padding = new Padding(12)
            };

            this.Controls.Add(pnlContent);
            this.Controls.Add(pnlTopBar);
            this.Controls.Add(pnlSidebar);

            // Sự kiện điều hướng menu
            btnTrangChu.Click += (s, e) => ShowHomeDashboard();
            btnMonHoc.Click += (s, e) => NavigateToModule(btnMonHoc, "QUẢN LÝ MÔN HỌC");
            btnLopSinhVien.Click += (s, e) => NavigateToModule(btnLopSinhVien, "QUẢN LÝ LỚP VÀ SINH VIÊN (SUBFORM)");
            btnGiaoVien.Click += (s, e) => NavigateToModule(btnGiaoVien, "QUẢN LÝ GIÁO VIÊN");
            btnTaoTaiKhoan.Click += (s, e) => NavigateToModule(btnTaoTaiKhoan, "QUẢN LÝ TÀI KHOẢN GIẢNG VIÊN (SQL LOGIN)");
            btnDoiMatKhau.Click += (s, e) => NavigateToModule(btnDoiMatKhau, "ĐỔI MẬT KHẨU TÀI KHOẢN SQL LOGIN");
            btnBackupRestore.Click += (s, e) => NavigateToModule(btnBackupRestore, "SAO LƯU & PHỤC HỒI CSDL (BACKUP / RESTORE)");
            btnXemKetQua.Click += (s, e) => NavigateToModule(btnXemKetQua, "7b. XEM KẾT QUẢ & IN LẠI CÁC CÂU ĐÃ THI");
            btnBangDiemMonHoc.Click += (s, e) => NavigateToModule(btnBangDiemMonHoc, "8. BẢNG ĐIỂM MÔN HỌC (REPORT THEO MẪU TRƯỜNG)");
            btnBoDe.Click += (s, e) => NavigateToModule(btnBoDe, "5. NHẬP ĐỀ");
            btnDangKyThi.Click += (s, e) => NavigateToModule(btnDangKyThi, "6. CHUẨN BỊ THI");
            btnThi.Click += (s, e) => NavigateToModule(btnThi, "7. THI TRẮC NGHIỆM");
        }

        private Button CreateSidebarButton(string text)
        {
            Button btn = new Button
            {
                Text = text,
                UseMnemonic = false,
                Size = new Size(248, 40),
                FlatStyle = FlatStyle.Flat,
                BackColor = Color.FromArgb(15, 23, 42),
                ForeColor = Color.FromArgb(226, 232, 240),
                Font = new Font("Segoe UI", 9.5F, FontStyle.Regular),
                TextAlign = ContentAlignment.MiddleLeft,
                Padding = new Padding(12, 0, 0, 0),
                Cursor = Cursors.Hand
            };
            btn.FlatAppearance.BorderSize = 0;
            btn.FlatAppearance.MouseOverBackColor = Color.FromArgb(30, 41, 59);
            return btn;
        }

        private void HighlightActiveButton(Button activeBtn)
        {
            Button[] allButtons = new Button[]
            {
                btnTrangChu, btnMonHoc, btnLopSinhVien, btnGiaoVien,
                btnTaoTaiKhoan, btnDoiMatKhau, btnBackupRestore,
                btnXemKetQua, btnBangDiemMonHoc, btnBoDe, btnDangKyThi, btnThi
            };

            foreach (Button btn in allButtons)
            {
                if (btn == activeBtn)
                {
                    btn.BackColor = Color.FromArgb(37, 99, 235);
                    btn.ForeColor = Color.White;
                    btn.Font = new Font("Segoe UI", 9.75F, FontStyle.Bold);
                }
                else
                {
                    btn.BackColor = Color.FromArgb(15, 23, 42);
                    btn.ForeColor = Color.FromArgb(226, 232, 240);
                    btn.Font = new Font("Segoe UI", 9.75F, FontStyle.Regular);
                }
            }
            _activeMenuButton = activeBtn;
        }

        /// <summary>
        /// Áp dụng phân quyền chặt chẽ dựa trên SQL Server Role (role_GiaoVien / role_SinhVien)
        /// </summary>
        private void ApplyRolePermissions()
        {
            if (!SessionManager.IsLoggedIn)
            {
                this.Close();
                return;
            }

            TaiKhoan user = SessionManager.CurrentUser;
            bool isGV = user.LaGiaoVien;

            lblUserNameInfo.Text = string.Format("{0}\n({1})", user.HoTen, user.MaNguoiDung);
            lblUserRoleBadge.Text = isGV ? "ROLE: role_GiaoVien" : "ROLE: role_SinhVien";
            lblUserRoleBadge.BackColor = isGV ? Color.FromArgb(22, 101, 52) : Color.FromArgb(30, 64, 175);

            lblSessionDetails.Text = isGV
                ? string.Format("SQL Login: {0} | DB User: {1} | Role: {2}", user.TenDangNhap, user.DbUserName, user.DatabaseRole)
                : string.Format("SQL Login (MASV): {0} | Lớp: {1} | Role: {2}", user.MaSV, user.MaLop, user.DatabaseRole);

            // Ẩn và khóa toàn bộ chức năng Quản trị nếu là Sinh viên
            btnMonHoc.Visible = isGV;
            btnMonHoc.Enabled = isGV;

            btnLopSinhVien.Visible = isGV;
            btnLopSinhVien.Enabled = isGV;

            btnGiaoVien.Visible = isGV;
            btnGiaoVien.Enabled = isGV;

            btnTaoTaiKhoan.Visible = isGV;
            btnTaoTaiKhoan.Enabled = isGV;

            btnDoiMatKhau.Visible = isGV;
            btnDoiMatKhau.Enabled = isGV;

            btnBackupRestore.Visible = isGV;
            btnBackupRestore.Enabled = isGV;

            btnBoDe.Visible = btnBoDe.Enabled = isGV;
            btnDangKyThi.Visible = btnDangKyThi.Enabled = isGV;
            btnThi.Visible = btnThi.Enabled = !isGV;

            // Mục 7b: Xem kết quả (in lại các câu đã thi) cho phép cả Giáo viên và Sinh viên (sinh viên chỉ xem được bài của mình)
            btnXemKetQua.Visible = true;
            btnXemKetQua.Enabled = true;

            // Mục 8: Bảng điểm môn học của lớp chỉ dành cho Giáo viên
            btnBangDiemMonHoc.Visible = isGV;
            btnBangDiemMonHoc.Enabled = isGV;
        }

        private void NavigateToModule(Button clickedButton, string title)
        {
            try
            {
                // Mục 7b (btnXemKetQua) cho phép cả Sinh viên lẫn Giáo viên; các mục quản trị khác bắt buộc role_GiaoVien
                if (clickedButton == btnThi)
                {
                    if (SessionManager.IsGiaoVien()) throw new UnauthorizedAccessException("Chỉ sinh viên được phép thi.");
                }
                else if (clickedButton != btnXemKetQua)
                {
                    SessionManager.EnsureGiaoVienPermission(title);
                }

                if (OnNavigateModule != null)
                {
                    if (!CloseActiveChild()) return;
                    OnNavigateModule(clickedButton);
                    HighlightActiveButton(clickedButton); lblCurrentPageTitle.Text = title;
                    return;
                }
                Form previous = _activeChildForm;

                if (clickedButton == btnBoDe) { OpenChildForm(new FrmBoDe()); }
                else if (clickedButton == btnDangKyThi) { OpenChildForm(new FrmDangKyThi()); }
                else if (clickedButton == btnThi) { OpenChildForm(new FrmThi()); }
                else if (clickedButton == btnMonHoc)
                {
                    OpenChildForm(new FrmMonHoc());
                }
                else if (clickedButton == btnLopSinhVien)
                {
                    OpenChildForm(new FrmLopSinhVien());
                }
                else if (clickedButton == btnGiaoVien)
                {
                    OpenChildForm(new FrmGiaoVien());
                }
                else if (clickedButton == btnTaoTaiKhoan)
                {
                    OpenChildForm(new FrmTaoTaiKhoan());
                }
                else if (clickedButton == btnDoiMatKhau)
                {
                    OpenChildForm(new FrmDoiMatKhau());
                }
                else if (clickedButton == btnBackupRestore)
                {
                    OpenChildForm(new FrmBackupRestore());
                }
                else if (clickedButton == btnXemKetQua)
                {
                    OpenChildForm(new FrmXemKetQua());
                }
                else if (clickedButton == btnBangDiemMonHoc)
                {
                    OpenChildForm(new FrmBangDiemMonHoc());
                }
                if (_activeChildForm != previous) { HighlightActiveButton(clickedButton); lblCurrentPageTitle.Text = title; }
            }
            catch (UnauthorizedAccessException authEx)
            {
                MessageBox.Show(authEx.Message, "Từ chối truy cập", MessageBoxButtons.OK, MessageBoxIcon.Stop);
            }
        }

        private bool CloseActiveChild()
        {
            if (_activeChildForm == null) return true;
            _activeChildForm.Close();
            if (!_activeChildForm.IsDisposed) return false;
            _activeChildForm = null;
            return true;
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            base.OnFormClosing(e);
            if (!e.Cancel && !CloseActiveChild()) e.Cancel = true;
        }

        public void OpenChildForm(Form childForm)
        {
            if (!CloseActiveChild()) { childForm.Dispose(); return; }
            pnlContent.Controls.Clear();
            _activeChildForm = childForm;
            childForm.TopLevel = false;
            childForm.FormBorderStyle = FormBorderStyle.None;
            childForm.Dock = DockStyle.Fill;
            pnlContent.Controls.Add(childForm);
            childForm.Show();
        }

        public void ShowHomeDashboard()
        {
            Form previous = _activeChildForm;
            string title = SessionManager.IsGiaoVien()
                ? "TRANG CHỦ TỔNG QUAN QUẢN TRỊ & TRẠNG THÁI SQL LOGIN (GIẢNG VIÊN)"
                : "TRANG CHỦ CỔNG THÔNG TIN THI TRẮC NGHIỆM (SINH VIÊN)";

            Form dashboard = new Form
            {
                BackColor = Color.FromArgb(241, 245, 249)
            };

            if (SessionManager.IsGiaoVien())
            {
                BuildGiaoVienDashboard(dashboard);
            }
            else
            {
                BuildSinhVienDashboard(dashboard);
            }

            OpenChildForm(dashboard);
            if (_activeChildForm != previous) { HighlightActiveButton(btnTrangChu); lblCurrentPageTitle.Text = title; }
        }

        private void BuildGiaoVienDashboard(Form container)
        {
            BackupRestoreBLL statBLL = new BackupRestoreBLL();
            TaiKhoanBLL tkBLL = new TaiKhoanBLL();

            DataTable dtStats = statBLL.LayThongKeDuLieuHienTai();
            DataTable dtTeachers = tkBLL.LayDanhSachTaiKhoanGiaoVien();

            int tongGiaoVien = dtTeachers != null ? dtTeachers.Rows.Count : 0;
            int soDangHoatDong = 0;
            int soDaVoHieuHoa = 0;
            int soChuaTao = 0;

            if (dtTeachers != null)
            {
                foreach (DataRow row in dtTeachers.Rows)
                {
                    string st = Convert.ToString(row["TRANGTHAI_TEXT"]).Trim();
                    if (string.Equals(st, "Đang hoạt động", StringComparison.OrdinalIgnoreCase))
                        soDangHoatDong++;
                    else if (string.Equals(st, "Đã vô hiệu hóa", StringComparison.OrdinalIgnoreCase))
                        soDaVoHieuHoa++;
                    else
                        soChuaTao++;
                }
            }

            int soCoLogin = soDangHoatDong + soDaVoHieuHoa;

            // 1. Header chào mừng + Nút Làm mới (Bố cục TableLayoutPanel co giãn, không bị tràn nút)
            Panel pnlWelcome = new Panel
            {
                Dock = DockStyle.Top,
                Height = 88,
                BackColor = Color.White,
                Padding = new Padding(16, 10, 16, 10)
            };

            TableLayoutPanel tblWelcome = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 3,
                RowCount = 1
            };
            tblWelcome.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100F));
            tblWelcome.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            tblWelcome.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            tblWelcome.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));

            Panel pnlWelcomeText = new Panel { Dock = DockStyle.Fill };

            Label lblWelcomeTitle = new Label
            {
                Text = string.Format("Xin chào Giảng viên: {0} (MAGV / SQL Login: {1} | Role: {2})",
                    SessionManager.CurrentUser.HoTen,
                    SessionManager.CurrentUser.MaGV,
                    SessionManager.CurrentUser.DatabaseRole),
                UseMnemonic = false,
                Font = new Font("Segoe UI", 12F, FontStyle.Bold),
                ForeColor = Color.FromArgb(185, 28, 28),
                Dock = DockStyle.Top,
                Height = 28,
                AutoEllipsis = true
            };

            Label lblWelcomeDesc = new Label
            {
                Text = "Số liệu Tổng quan bên dưới được đối chiếu trực tiếp từ bảng GIAOVIEN kết hợp sys.server_principals, sys.database_principals và role_GiaoVien.",
                UseMnemonic = false,
                Font = new Font("Segoe UI", 9.25F, FontStyle.Regular),
                ForeColor = Color.FromArgb(71, 85, 105),
                Dock = DockStyle.Fill
            };

            pnlWelcomeText.Controls.Add(lblWelcomeDesc);
            pnlWelcomeText.Controls.Add(lblWelcomeTitle);

            Button btnRefreshOverview = new Button
            {
                Text = "Làm mới Tổng quan",
                UseMnemonic = false,
                Size = new Size(152, 36),
                Margin = new Padding(8, 16, 4, 0),
                BackColor = Color.FromArgb(37, 99, 235),
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 9.25F, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btnRefreshOverview.FlatAppearance.BorderSize = 0;
            btnRefreshOverview.Click += (s, e) => ShowHomeDashboard();

            Button btnOpenAccountMgr = new Button
            {
                Text = "Mở Quản lý TK Login",
                UseMnemonic = false,
                Size = new Size(162, 36),
                Margin = new Padding(4, 16, 0, 0),
                BackColor = Color.FromArgb(22, 163, 74),
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 9.25F, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btnOpenAccountMgr.FlatAppearance.BorderSize = 0;
            btnOpenAccountMgr.Click += (s, e) => NavigateToModule(btnTaoTaiKhoan, "QUẢN LÝ TÀI KHOẢN GIẢNG VIÊN (SQL LOGIN)");

            tblWelcome.Controls.Add(pnlWelcomeText, 0, 0);
            tblWelcome.Controls.Add(btnRefreshOverview, 1, 0);
            tblWelcome.Controls.Add(btnOpenAccountMgr, 2, 0);
            pnlWelcome.Controls.Add(tblWelcome);

            // 2. Hàng 5 thẻ số liệu Tổng quan Giáo viên & SQL Login (Theo đúng Mục VII)
            TableLayoutPanel tblCards = new TableLayoutPanel
            {
                Dock = DockStyle.Top,
                Height = 96,
                ColumnCount = 5,
                RowCount = 1,
                Padding = new Padding(0, 8, 0, 8)
            };
            for (int i = 0; i < 5; i++)
            {
                tblCards.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 20F));
            }
            tblCards.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));

            tblCards.Controls.Add(CreateMetricCard("1. Tổng số giáo viên", tongGiaoVien.ToString(), "Bảng GIAOVIEN", Color.FromArgb(30, 41, 59)), 0, 0);
            tblCards.Controls.Add(CreateMetricCard("2. Số GV có SQL Login", soCoLogin.ToString(), "sys.server_principals", Color.FromArgb(37, 99, 235)), 1, 0);
            tblCards.Controls.Add(CreateMetricCard("3. Login đang hoạt động", soDangHoatDong.ToString(), "is_disabled = 0", Color.FromArgb(22, 163, 74)), 2, 0);
            tblCards.Controls.Add(CreateMetricCard("4. Login đã vô hiệu hóa", soDaVoHieuHoa.ToString(), "is_disabled = 1", Color.FromArgb(220, 38, 38)), 3, 0);
            tblCards.Controls.Add(CreateMetricCard("5. GV chưa cấp Login", soChuaTao.ToString(), "Chưa có SQL Login", Color.FromArgb(217, 119, 6)), 4, 0);

            // 3. Khu vực 2 bảng đối chiếu chi tiết
            SplitContainer splitOverview = new SplitContainer
            {
                Dock = DockStyle.Fill,
                Orientation = Orientation.Horizontal,
                Size = new Size(1000, 440),
                SplitterDistance = 215
            };

            GroupBox grpTeacherLogins = new GroupBox
            {
                Text = "Danh sách đối chiếu Giáo viên && SQL Server Login (Bao gồm GV-8-4)",
                Dock = DockStyle.Fill,
                BackColor = Color.White,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold),
                ForeColor = Color.FromArgb(30, 41, 59),
                Padding = new Padding(10)
            };

            DataGridView dgvTeacherLogins = CreateReadOnlyGrid();
            dgvTeacherLogins.DataSource = dtTeachers;
            dgvTeacherLogins.DataBindingComplete += (s, e) =>
            {
                if (dgvTeacherLogins.Columns.Contains("MAGV"))
                    dgvTeacherLogins.Columns["MAGV"].HeaderText = "MAGV";
                if (dgvTeacherLogins.Columns.Contains("HO"))
                    dgvTeacherLogins.Columns["HO"].HeaderText = "HO (Họ đệm)";
                if (dgvTeacherLogins.Columns.Contains("TEN"))
                    dgvTeacherLogins.Columns["TEN"].HeaderText = "TEN (Tên)";
                if (dgvTeacherLogins.Columns.Contains("TENDANGNHAP"))
                    dgvTeacherLogins.Columns["TENDANGNHAP"].HeaderText = "Username (SQL Login)";
                if (dgvTeacherLogins.Columns.Contains("TRANGTHAI_TEXT"))
                    dgvTeacherLogins.Columns["TRANGTHAI_TEXT"].HeaderText = "Trạng thái Login";
                if (dgvTeacherLogins.Columns.Contains("HANHDONG_TEXT"))
                    dgvTeacherLogins.Columns["HANHDONG_TEXT"].HeaderText = "Hành động tương ứng";

                string[] hiddenCols = { "HOTEN_GV", "TRANGTHAI_CODE", "CO_LOGIN", "CO_DB_USER", "THUOC_ROLE_GV", "IS_DISABLED", "NGAYTAO" };
                foreach (string col in hiddenCols)
                {
                    if (dgvTeacherLogins.Columns.Contains(col))
                    {
                        dgvTeacherLogins.Columns[col].Visible = false;
                    }
                }
            };
            grpTeacherLogins.Controls.Add(dgvTeacherLogins);
            splitOverview.Panel1.Controls.Add(grpTeacherLogins);

            GroupBox grpStats = new GroupBox
            {
                Text = "Thống kê tổng hợp toàn bộ dữ liệu nền trong SQL Server (Database: TRAC_NGHIEM)",
                Dock = DockStyle.Fill,
                BackColor = Color.White,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold),
                ForeColor = Color.FromArgb(30, 41, 59),
                Padding = new Padding(10)
            };

            DataGridView dgvStats = CreateReadOnlyGrid();
            dgvStats.DataSource = dtStats;
            grpStats.Controls.Add(dgvStats);
            splitOverview.Panel2.Controls.Add(grpStats);

            container.Controls.Add(splitOverview);
            container.Controls.Add(tblCards);
            container.Controls.Add(pnlWelcome);
        }

        private Panel CreateMetricCard(string title, string numberText, string subtitle, Color accentColor)
        {
            Panel card = new Panel
            {
                Dock = DockStyle.Fill,
                BackColor = Color.White,
                Margin = new Padding(4, 0, 4, 0),
                Padding = new Padding(10, 6, 10, 6)
            };

            Label lblTitle = new Label
            {
                Text = title,
                Font = new Font("Segoe UI", 8.8F, FontStyle.Bold),
                ForeColor = Color.FromArgb(71, 85, 105),
                Location = new Point(10, 6),
                AutoSize = true
            };

            Label lblValue = new Label
            {
                Text = numberText,
                Font = new Font("Segoe UI", 17F, FontStyle.Bold),
                ForeColor = accentColor,
                Location = new Point(10, 26),
                AutoSize = true
            };

            Label lblSub = new Label
            {
                Text = subtitle,
                Font = new Font("Segoe UI", 8F, FontStyle.Italic),
                ForeColor = Color.FromArgb(100, 116, 139),
                Location = new Point(10, 58),
                AutoSize = true
            };

            card.Controls.Add(lblTitle);
            card.Controls.Add(lblValue);
            card.Controls.Add(lblSub);
            return card;
        }

        private void BuildSinhVienDashboard(Form container)
        {
            TaiKhoan sv = SessionManager.CurrentUser;

            Panel pnlInfo = new Panel
            {
                Dock = DockStyle.Top,
                Height = 118,
                BackColor = Color.White,
                Padding = new Padding(18, 12, 18, 12)
            };

            TableLayoutPanel tblSvInfo = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 2,
                RowCount = 1
            };
            tblSvInfo.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100F));
            tblSvInfo.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            tblSvInfo.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));

            Panel pnlSvText = new Panel { Dock = DockStyle.Fill };

            Label lblSvHeader = new Label
            {
                Text = string.Format("Sinh viên: {0}  |  SQL Login (MASV): {1}  |  Lớp: {2} - {3}",
                    sv.HoTen, sv.MaSV, sv.MaLop, sv.TenLop),
                UseMnemonic = false,
                Font = new Font("Segoe UI", 12F, FontStyle.Bold),
                ForeColor = Color.FromArgb(30, 64, 175),
                Dock = DockStyle.Top,
                Height = 28,
                AutoEllipsis = true
            };

            Label lblSvNote = new Label
            {
                Text = "Phân quyền bảo mật (SQL Role: role_SinhVien): Tài khoản Sinh viên chỉ được phép xem lịch thi của lớp mình và kết quả điểm thi cá nhân. " +
                       "Toàn bộ chức năng Quản trị dữ liệu nền bị chặn ở cả giao diện C# và SQL Server.",
                UseMnemonic = false,
                Font = new Font("Segoe UI", 9.25F, FontStyle.Regular),
                ForeColor = Color.FromArgb(71, 85, 105),
                Dock = DockStyle.Fill
            };

            pnlSvText.Controls.Add(lblSvNote);
            pnlSvText.Controls.Add(lblSvHeader);

            Button btnOpen7b = new Button
            {
                Text = "Mở Mục 7b: In lại các câu đã thi",
                UseMnemonic = false,
                Size = new Size(235, 38),
                Margin = new Padding(12, 20, 0, 0),
                BackColor = Color.FromArgb(185, 28, 28),
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 9.5F, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btnOpen7b.FlatAppearance.BorderSize = 0;
            btnOpen7b.Click += (s, e) => NavigateToModule(btnXemKetQua, "7b. XEM KẾT QUẢ & IN LẠI CÁC CÂU ĐÃ THI");

            tblSvInfo.Controls.Add(pnlSvText, 0, 0);
            tblSvInfo.Controls.Add(btnOpen7b, 1, 0);
            pnlInfo.Controls.Add(tblSvInfo);

            SplitContainer split = new SplitContainer
            {
                Dock = DockStyle.Fill,
                Orientation = Orientation.Horizontal,
                Size = new Size(1000, 440),
                SplitterDistance = 210
            };

            // Khu vực 1: Lịch thi của lớp sinh viên (Stored Procedure)
            GroupBox grpLichThi = new GroupBox
            {
                Text = string.Format("Lịch thi trắc nghiệm đã đăng ký cho lớp [{0}]", sv.MaLop),
                Dock = DockStyle.Fill,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold)
            };

            DataGridView dgvLichThi = CreateReadOnlyGrid();
            dgvLichThi.DataSource = DatabaseConnection.ExecuteQuery(
                "dbo.sp_LayLichThiSinhVien",
                CommandType.StoredProcedure,
                new SqlParameter("@MaLop", SqlDbType.NChar, 8) { Value = sv.MaLop });
            grpLichThi.Controls.Add(dgvLichThi);
            split.Panel1.Controls.Add(grpLichThi);

            // Khu vực 2: Kết quả điểm thi của riêng sinh viên đang đăng nhập (Stored Procedure kiểm tra SUSER_SNAME())
            GroupBox grpKetQua = new GroupBox
            {
                Text = string.Format("Kết quả điểm thi cá nhân của sinh viên [{0} - {1}] (Đối chiếu SUSER_SNAME() = MASV)", sv.MaSV, sv.HoTen),
                Dock = DockStyle.Fill,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold)
            };

            DataGridView dgvDiem = CreateReadOnlyGrid();
            dgvDiem.DataSource = DatabaseConnection.ExecuteQuery(
                "dbo.sp_LayKetQuaThiCaNhan",
                CommandType.StoredProcedure,
                new SqlParameter("@MaSV", SqlDbType.NChar, 8) { Value = sv.MaSV });
            grpKetQua.Controls.Add(dgvDiem);
            split.Panel2.Controls.Add(grpKetQua);

            container.Controls.Add(split);
            container.Controls.Add(new Panel { Dock = DockStyle.Top, Height = 12 });
            container.Controls.Add(pnlInfo);
        }

        private DataGridView CreateReadOnlyGrid()
        {
            DataGridView dgv = new DataGridView
            {
                Dock = DockStyle.Fill,
                BackgroundColor = Color.White,
                BorderStyle = BorderStyle.None,
                ReadOnly = true,
                AllowUserToAddRows = false,
                AllowUserToDeleteRows = false,
                AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                SelectionMode = DataGridViewSelectionMode.FullRowSelect,
                RowHeadersVisible = false,
                ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.EnableResizing,
                ColumnHeadersHeight = 34,
                Font = new Font("Segoe UI", 9.5F, FontStyle.Regular)
            };
            dgv.RowTemplate.Height = 30;
            return dgv;
        }

        private void BtnDangXuat_Click(object sender, EventArgs e)
        {
            DialogResult confirm = MessageBox.Show(
                "Bạn có muốn đăng xuất khỏi phiên làm việc hiện tại không?",
                "Xác nhận đăng xuất",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Question);

            if (confirm == DialogResult.Yes)
            {
                if (!CloseActiveChild()) return;
                SessionManager.ClearSession();
                this.DialogResult = DialogResult.Retry;
                this.Close();
            }
        }

        public Button BtnMonHoc { get { return btnMonHoc; } }
        public Button BtnLopSinhVien { get { return btnLopSinhVien; } }
        public Button BtnGiaoVien { get { return btnGiaoVien; } }
        public Button BtnTaoTaiKhoan { get { return btnTaoTaiKhoan; } }
        public Button BtnDoiMatKhau { get { return btnDoiMatKhau; } }
        public Button BtnBackupRestore { get { return btnBackupRestore; } }
        public Button BtnXemKetQua { get { return btnXemKetQua; } }
        public Button BtnBangDiemMonHoc { get { return btnBangDiemMonHoc; } }
    }
}
