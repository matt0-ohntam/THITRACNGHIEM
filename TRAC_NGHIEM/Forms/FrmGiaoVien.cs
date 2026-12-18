using System;
using System.Data;
using System.Drawing;
using System.Windows.Forms;
using TRAC_NGHIEM.BLL;
using TRAC_NGHIEM.Helpers;
using TRAC_NGHIEM.Models;

namespace TRAC_NGHIEM.Forms
{
    /// <summary>
    /// Form Quản lý Giáo viên (Bảng GIAOVIEN).
    /// Đầy đủ chức năng theo đề gốc: Thêm, Xóa, Hiệu chỉnh (Sửa), Tìm, Ghi.
    /// (Tuân thủ đúng yêu cầu đề bài: Không tự thêm nút Phục hồi trên Form Giáo viên).
    /// </summary>
    public class FrmGiaoVien : Form
    {
        private enum EditMode
        {
            None,
            Adding,
            Editing
        }

        private readonly GiaoVienBLL _bll = new GiaoVienBLL();
        private EditMode _currentMode = EditMode.None;

        private Panel pnlToolbar;
        private Button btnThem;
        private Button btnHieuChinh;
        private Button btnXoa;
        private Button btnGhi;
        private Button btnLamMoi;

        private Panel pnlInputAndSearch;
        private GroupBox grpInput;
        private Label lblMaGV;
        private TextBox txtMaGV;
        private Label lblHo;
        private TextBox txtHo;
        private Label lblTen;
        private TextBox txtTen;
        private Label lblSoDT;
        private TextBox txtSoDT;
        private Label lblDiaChi;
        private TextBox txtDiaChi;
        private Label lblModeStatus;

        private GroupBox grpSearch;
        private Label lblSearchTitle;
        private TextBox txtTimKiem;
        private Button btnTim;
        private Button btnTatCa;

        private GroupBox grpGrid;
        private DataGridView dgvGiaoVien;

        public FrmGiaoVien()
        {
            InitializeComponent();
            LoadDanhSachGiaoVien();
            SetControlState(EditMode.None);
        }

        private void InitializeComponent()
        {
            this.Size = new Size(1000, 620);
            this.BackColor = Color.FromArgb(241, 245, 249);
            this.Font = new Font("Segoe UI", 10F, FontStyle.Regular);
            this.Padding = new Padding(4);

            // 1. Thanh công cụ (Thêm, Hiệu chỉnh, Xóa, Ghi, Làm mới)
            pnlToolbar = new Panel
            {
                Dock = DockStyle.Top,
                Height = 56,
                BackColor = Color.White,
                Padding = new Padding(12, 8, 12, 8)
            };

            btnThem = CreateActionButton("Thêm", Color.FromArgb(22, 163, 74), 12);
            btnHieuChinh = CreateActionButton("Hiệu chỉnh", Color.FromArgb(37, 99, 235), 144);
            btnXoa = CreateActionButton("Xóa", Color.FromArgb(220, 38, 38), 276);
            btnGhi = CreateActionButton("Ghi (Lưu)", Color.FromArgb(217, 119, 6), 408);
            btnLamMoi = CreateActionButton("Làm mới / Hủy", Color.FromArgb(71, 85, 105), 540);

            btnThem.Click += BtnThem_Click;
            btnHieuChinh.Click += BtnHieuChinh_Click;
            btnXoa.Click += BtnXoa_Click;
            btnGhi.Click += BtnGhi_Click;
            btnLamMoi.Click += BtnLamMoi_Click;

            pnlToolbar.Controls.AddRange(new Control[]
            {
                btnThem, btnHieuChinh, btnXoa, btnGhi, btnLamMoi
            });

            // 2. Khu vực nhập liệu & tìm kiếm (TableLayoutPanel 2 cột co giãn không tràn viền)
            pnlInputAndSearch = new Panel
            {
                Dock = DockStyle.Top,
                Height = 172,
                Padding = new Padding(0, 8, 0, 8)
            };

            TableLayoutPanel tblMid = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 2,
                RowCount = 1
            };
            tblMid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 66F));
            tblMid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 34F));
            tblMid.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));

            grpInput = new GroupBox
            {
                Text = "Thông tin Giáo viên (Bảng GIAOVIEN)",
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 0, 6, 0),
                Padding = new Padding(12, 20, 12, 8),
                BackColor = Color.White,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold)
            };

            TableLayoutPanel tblInput = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 4,
                RowCount = 4
            };
            tblInput.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 21F));
            tblInput.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 35F));
            tblInput.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 19F));
            tblInput.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 25F));
            tblInput.RowStyles.Add(new RowStyle(SizeType.Absolute, 20F));
            tblInput.RowStyles.Add(new RowStyle(SizeType.Absolute, 34F));
            tblInput.RowStyles.Add(new RowStyle(SizeType.Absolute, 20F));
            tblInput.RowStyles.Add(new RowStyle(SizeType.Absolute, 34F));

            lblMaGV = CreateLabel("Mã GV (MAGV):");
            txtMaGV = new TextBox
            {
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 2, 10, 2),
                MaxLength = 8,
                CharacterCasing = CharacterCasing.Upper,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold)
            };

            lblHo = CreateLabel("Họ và tên đệm (HO):");
            txtHo = new TextBox
            {
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 2, 10, 2),
                MaxLength = 40,
                Font = new Font("Segoe UI", 10F, FontStyle.Regular)
            };

            lblTen = CreateLabel("Tên (TEN):");
            txtTen = new TextBox
            {
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 2, 10, 2),
                MaxLength = 10,
                Font = new Font("Segoe UI", 10F, FontStyle.Regular)
            };

            lblSoDT = CreateLabel("Số ĐT (SODTLL):");
            txtSoDT = new TextBox
            {
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 2, 0, 2),
                MaxLength = 12,
                Font = new Font("Segoe UI", 10F, FontStyle.Regular)
            };

            lblDiaChi = CreateLabel("Địa chỉ (DIACHI - Tối đa 50 ký tự):");
            txtDiaChi = new TextBox
            {
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 2, 10, 2),
                MaxLength = 50,
                Font = new Font("Segoe UI", 10F, FontStyle.Regular)
            };

            lblModeStatus = new Label
            {
                Text = "Chế độ: Xem dữ liệu",
                UseMnemonic = false,
                Dock = DockStyle.Fill,
                TextAlign = ContentAlignment.MiddleLeft,
                AutoEllipsis = true,
                Font = new Font("Segoe UI", 9F, FontStyle.Italic),
                ForeColor = Color.FromArgb(37, 99, 235)
            };

            tblInput.Controls.Add(lblMaGV, 0, 0);
            tblInput.Controls.Add(lblHo, 1, 0);
            tblInput.Controls.Add(lblTen, 2, 0);
            tblInput.Controls.Add(lblSoDT, 3, 0);

            tblInput.Controls.Add(txtMaGV, 0, 1);
            tblInput.Controls.Add(txtHo, 1, 1);
            tblInput.Controls.Add(txtTen, 2, 1);
            tblInput.Controls.Add(txtSoDT, 3, 1);

            tblInput.Controls.Add(lblDiaChi, 0, 2);
            tblInput.SetColumnSpan(lblDiaChi, 2);

            tblInput.Controls.Add(txtDiaChi, 0, 3);
            tblInput.SetColumnSpan(txtDiaChi, 2);

            tblInput.Controls.Add(lblModeStatus, 2, 3);
            tblInput.SetColumnSpan(lblModeStatus, 2);
            grpInput.Controls.Add(tblInput);

            grpSearch = new GroupBox
            {
                Text = "Tìm kiếm Giáo viên",
                Dock = DockStyle.Fill,
                Margin = new Padding(6, 0, 0, 0),
                Padding = new Padding(12, 20, 12, 8),
                BackColor = Color.White,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold)
            };

            TableLayoutPanel tblSearch = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 2,
                RowCount = 3
            };
            tblSearch.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50F));
            tblSearch.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50F));
            tblSearch.RowStyles.Add(new RowStyle(SizeType.Absolute, 22F));
            tblSearch.RowStyles.Add(new RowStyle(SizeType.Absolute, 36F));
            tblSearch.RowStyles.Add(new RowStyle(SizeType.Percent, 100F));

            lblSearchTitle = CreateLabel("Nhập Mã GV, Họ tên hoặc Số ĐT:");
            txtTimKiem = new TextBox
            {
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 2, 0, 2),
                Font = new Font("Segoe UI", 10F, FontStyle.Regular)
            };
            txtTimKiem.KeyDown += (s, e) =>
            {
                if (e.KeyCode == Keys.Enter)
                {
                    e.SuppressKeyPress = true;
                    BtnTim_Click(s, e);
                }
            };

            btnTim = new Button
            {
                Text = "Tìm kiếm",
                UseMnemonic = false,
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 4, 5, 4),
                BackColor = Color.FromArgb(37, 99, 235),
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 9.5F, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btnTim.FlatAppearance.BorderSize = 0;
            btnTim.Click += BtnTim_Click;

            btnTatCa = new Button
            {
                Text = "Hiện tất cả",
                UseMnemonic = false,
                Dock = DockStyle.Fill,
                Margin = new Padding(5, 4, 0, 4),
                BackColor = Color.FromArgb(100, 116, 139),
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 9.5F, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btnTatCa.FlatAppearance.BorderSize = 0;
            btnTatCa.Click += (s, e) =>
            {
                txtTimKiem.Clear();
                LoadDanhSachGiaoVien();
            };

            tblSearch.Controls.Add(lblSearchTitle, 0, 0);
            tblSearch.SetColumnSpan(lblSearchTitle, 2);
            tblSearch.Controls.Add(txtTimKiem, 0, 1);
            tblSearch.SetColumnSpan(txtTimKiem, 2);
            tblSearch.Controls.Add(btnTim, 0, 2);
            tblSearch.Controls.Add(btnTatCa, 1, 2);
            grpSearch.Controls.Add(tblSearch);

            tblMid.Controls.Add(grpInput, 0, 0);
            tblMid.Controls.Add(grpSearch, 1, 0);
            pnlInputAndSearch.Controls.Add(tblMid);

            // 3. Bảng DataGridView
            grpGrid = new GroupBox
            {
                Text = "Danh sách Giáo viên trong hệ thống",
                Dock = DockStyle.Fill,
                BackColor = Color.White,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold),
                Padding = new Padding(10)
            };

            dgvGiaoVien = new DataGridView
            {
                Dock = DockStyle.Fill,
                BackgroundColor = Color.White,
                BorderStyle = BorderStyle.None,
                ReadOnly = true,
                AllowUserToAddRows = false,
                AllowUserToDeleteRows = false,
                AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                SelectionMode = DataGridViewSelectionMode.FullRowSelect,
                MultiSelect = false,
                RowHeadersVisible = false,
                ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.EnableResizing,
                ColumnHeadersHeight = 35,
                Font = new Font("Segoe UI", 10F, FontStyle.Regular)
            };
            dgvGiaoVien.ColumnHeadersDefaultCellStyle.Font = new Font("Segoe UI", 10F, FontStyle.Bold);
            dgvGiaoVien.RowTemplate.Height = 32;
            dgvGiaoVien.SelectionChanged += DgvGiaoVien_SelectionChanged;

            grpGrid.Controls.Add(dgvGiaoVien);

            this.Controls.Add(grpGrid);
            this.Controls.Add(pnlInputAndSearch);
            this.Controls.Add(pnlToolbar);
        }

        private Label CreateLabel(string text)
        {
            return new Label
            {
                Text = text,
                UseMnemonic = false,
                Dock = DockStyle.Fill,
                AutoEllipsis = true,
                Font = new Font("Segoe UI", 9F, FontStyle.Regular),
                ForeColor = Color.FromArgb(51, 65, 85)
            };
        }

        private Button CreateActionButton(string text, Color backColor, int left)
        {
            Button btn = new Button
            {
                Text = text,
                UseMnemonic = false,
                Location = new Point(left, 8),
                Size = new Size(124, 38),
                BackColor = backColor,
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 9.5F, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btn.FlatAppearance.BorderSize = 0;
            return btn;
        }

        private void SetControlState(EditMode mode)
        {
            _currentMode = mode;
            bool editing = (mode != EditMode.None);

            txtMaGV.ReadOnly = (mode != EditMode.Adding);
            txtHo.ReadOnly = !editing;
            txtTen.ReadOnly = !editing;
            txtSoDT.ReadOnly = !editing;
            txtDiaChi.ReadOnly = !editing;

            btnThem.Enabled = !editing;
            btnHieuChinh.Enabled = !editing && dgvGiaoVien.CurrentRow != null;
            btnXoa.Enabled = !editing && dgvGiaoVien.CurrentRow != null;
            btnGhi.Enabled = editing;
            dgvGiaoVien.Enabled = !editing;

            if (mode == EditMode.Adding)
            {
                lblModeStatus.Text = "Đang THÊM MỚI -> Nhấn [Ghi (Lưu)]";
                lblModeStatus.ForeColor = Color.FromArgb(22, 163, 74);
            }
            else if (mode == EditMode.Editing)
            {
                lblModeStatus.Text = "Đang HIỆU CHỈNH -> Nhấn [Ghi (Lưu)]";
                lblModeStatus.ForeColor = Color.FromArgb(217, 119, 6);
            }
            else
            {
                lblModeStatus.Text = "Chế độ: Xem dữ liệu";
                lblModeStatus.ForeColor = Color.FromArgb(37, 99, 235);
            }
        }

        private void LoadDanhSachGiaoVien()
        {
            DataTable dt = _bll.LayDanhSachGiaoVien();
            BindGrid(dt);
        }

        private void BindGrid(DataTable dt)
        {
            dgvGiaoVien.DataSource = dt;
            if (dgvGiaoVien.Columns.Contains("MAGV"))
                dgvGiaoVien.Columns["MAGV"].HeaderText = "Mã GV (MAGV)";
            if (dgvGiaoVien.Columns.Contains("HO"))
                dgvGiaoVien.Columns["HO"].HeaderText = "Họ và tên đệm";
            if (dgvGiaoVien.Columns.Contains("TEN"))
                dgvGiaoVien.Columns["TEN"].HeaderText = "Tên";
            if (dgvGiaoVien.Columns.Contains("HOTEN"))
                dgvGiaoVien.Columns["HOTEN"].Visible = false;
            if (dgvGiaoVien.Columns.Contains("SODTLL"))
                dgvGiaoVien.Columns["SODTLL"].HeaderText = "Số ĐT liên lạc";
            if (dgvGiaoVien.Columns.Contains("DIACHI"))
                dgvGiaoVien.Columns["DIACHI"].HeaderText = "Địa chỉ";
            if (dgvGiaoVien.Columns.Contains("TENDANGNHAP"))
                dgvGiaoVien.Columns["TENDANGNHAP"].HeaderText = "Username (SQL Login)";
            if (dgvGiaoVien.Columns.Contains("TRANGTHAI_MOTA"))
                dgvGiaoVien.Columns["TRANGTHAI_MOTA"].HeaderText = "Trạng thái Login";
            if (dgvGiaoVien.Columns.Contains("TRANGTHAI_LOGIN"))
                dgvGiaoVien.Columns["TRANGTHAI_LOGIN"].Visible = false;
            if (dgvGiaoVien.Columns.Contains("TRANGTHAI_TK"))
                dgvGiaoVien.Columns["TRANGTHAI_TK"].Visible = false;
            if (dgvGiaoVien.Columns.Contains("CO_TAI_KHOAN"))
                dgvGiaoVien.Columns["CO_TAI_KHOAN"].Visible = false;
            if (dgvGiaoVien.Columns.Contains("SO_CAU_DA_SOAN"))
                dgvGiaoVien.Columns["SO_CAU_DA_SOAN"].HeaderText = "Số câu BODE";
            if (dgvGiaoVien.Columns.Contains("SO_LICH_DANG_KY"))
                dgvGiaoVien.Columns["SO_LICH_DANG_KY"].HeaderText = "Số lịch thi";
        }

        private void DgvGiaoVien_SelectionChanged(object sender, EventArgs e)
        {
            if (_currentMode != EditMode.None) return;

            if (dgvGiaoVien.CurrentRow != null && dgvGiaoVien.CurrentRow.Index >= 0)
            {
                DataGridViewRow row = dgvGiaoVien.CurrentRow;
                txtMaGV.Text = Convert.ToString(row.Cells["MAGV"].Value).Trim();
                txtHo.Text = Convert.ToString(row.Cells["HO"].Value).Trim();
                txtTen.Text = Convert.ToString(row.Cells["TEN"].Value).Trim();
                txtSoDT.Text = Convert.ToString(row.Cells["SODTLL"].Value).Trim();
                txtDiaChi.Text = Convert.ToString(row.Cells["DIACHI"].Value).Trim();
                btnHieuChinh.Enabled = true;
                btnXoa.Enabled = true;
            }
            else
            {
                txtMaGV.Clear();
                txtHo.Clear();
                txtTen.Clear();
                txtSoDT.Clear();
                txtDiaChi.Clear();
                btnHieuChinh.Enabled = false;
                btnXoa.Enabled = false;
            }
        }

        private void BtnThem_Click(object sender, EventArgs e)
        {
            txtMaGV.Clear();
            txtHo.Clear();
            txtTen.Clear();
            txtSoDT.Clear();
            txtDiaChi.Clear();
            SetControlState(EditMode.Adding);
            txtMaGV.Focus();
        }

        private void BtnHieuChinh_Click(object sender, EventArgs e)
        {
            if (dgvGiaoVien.CurrentRow == null) return;
            SetControlState(EditMode.Editing);
            txtHo.Focus();
        }

        private void BtnGhi_Click(object sender, EventArgs e)
        {
            GiaoVien gv = new GiaoVien
            {
                MaGV = txtMaGV.Text,
                Ho = txtHo.Text,
                Ten = txtTen.Text,
                SoDTLL = txtSoDT.Text,
                DiaChi = txtDiaChi.Text
            };

            string thongBao;
            bool ok = (_currentMode == EditMode.Adding)
                ? _bll.ThemGiaoVien(gv, out thongBao)
                : _bll.CapNhatGiaoVien(gv, out thongBao);

            if (ok)
            {
                MessageBox.Show(thongBao, "Thành công", MessageBoxButtons.OK, MessageBoxIcon.Information);
                SetControlState(EditMode.None);
                LoadDanhSachGiaoVien();
                SelectRowByMaGV(gv.MaGV);
            }
            else
            {
                MessageBox.Show(thongBao, "Lỗi dữ liệu Giáo viên", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private void BtnXoa_Click(object sender, EventArgs e)
        {
            if (dgvGiaoVien.CurrentRow == null) return;

            string maGV = Convert.ToString(dgvGiaoVien.CurrentRow.Cells["MAGV"].Value).Trim();
            string hoTen = Convert.ToString(dgvGiaoVien.CurrentRow.Cells["HOTEN"].Value).Trim();

            DialogResult confirm = MessageBox.Show(
                string.Format("Bạn có chắc chắn muốn xóa giáo viên [{0} - {1}] không?", maGV, hoTen),
                "Xác nhận xóa giáo viên",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Question);

            if (confirm != DialogResult.Yes) return;

            string thongBao;
            if (_bll.XoaGiaoVien(maGV, out thongBao))
            {
                MessageBox.Show(thongBao, "Đã xóa giáo viên", MessageBoxButtons.OK, MessageBoxIcon.Information);
                LoadDanhSachGiaoVien();
            }
            else
            {
                MessageBox.Show(thongBao, "Không thể xóa giáo viên", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void BtnTim_Click(object sender, EventArgs e)
        {
            DataTable dt = _bll.TimKiemGiaoVien(txtTimKiem.Text.Trim());
            BindGrid(dt);
        }

        private void BtnLamMoi_Click(object sender, EventArgs e)
        {
            SetControlState(EditMode.None);
            txtTimKiem.Clear();
            LoadDanhSachGiaoVien();
        }

        private void SelectRowByMaGV(string maGV)
        {
            foreach (DataGridViewRow row in dgvGiaoVien.Rows)
            {
                if (string.Equals(Convert.ToString(row.Cells["MAGV"].Value).Trim(), maGV.Trim(), StringComparison.OrdinalIgnoreCase))
                {
                    row.Selected = true;
                    dgvGiaoVien.CurrentCell = row.Cells[0];
                    break;
                }
            }
        }
    }
}

