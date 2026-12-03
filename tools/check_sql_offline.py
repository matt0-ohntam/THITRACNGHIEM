"""Offline sanity check cho sql/04 + sql/06 (stdlib only).

KHÔNG phải trình phân tích cú pháp T-SQL: chỉ bắt các lỗi cấu trúc đã từng gặp
(comment không đóng, thiếu object/GO, thân SP bị hoán đổi INSERT/UPDATE, dùng
biến chưa khai báo trong một batch, lệnh cấm, lời gọi chấm điểm thiếu tham số,
tài liệu còn claim cũ). Muốn kiểm cú pháp thật: chạy SET PARSEONLY ON trên một
instance SQL Server đã cài.

Chạy: python tools/check_sql_offline.py      (exit 0 = pass)
"""
import io
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FAILS = []

EXPECTED = [
    'fn_KiemTraSoLuongCauHoi',          # TVF
    'sp_ThemCauHoi',
    'sp_SuaCauHoi',
    'sp_XoaCauHoi',
    'sp_LayDanhSachBoDe',
    'sp_KiemTraChiTietSoLuongDeThi',
    'sp_DangKyThi',
    'sp_LayThongTinThi',
    'sp_LayDeThi',
    'sp_NopBaiVaChamDiem',
]

# Ham he thong co the xuat hien dang @ten (truoc '(' hoac khong tham so)
GLOBALS = {
    'ERROR_LINE', 'ERROR_MESSAGE', 'ERROR_NUMBER', 'ERROR_SEVERITY', 'ERROR_STATE',
    'ERROR_PROCEDURE', 'XACT_STATE', 'TRANCOUNT', 'ROWCOUNT', 'SCOPE_IDENTITY',
    'IDENT_CURRENT', 'GETDATE', 'SYSDATETIME', 'NEWID', 'CEILING', 'FLOOR', 'ROUND',
    'SUBSTRING', 'CHARINDEX', 'REPLACE', 'LTRIM', 'RTRIM', 'UPPER', 'LOWER', 'LEN',
    'TRY_CAST', 'TRY_CONVERT', 'CONVERT', 'ISNULL', 'NULLIF', 'STUFF',
    'STRING_SPLIT', 'STRING_AGG', 'CHOOSE', 'COUNT', 'MAX', 'MIN', 'SUM', 'AVG',
    'SCHEMA_ID', 'IIF', 'ABS', 'DATEDIFF', 'DATEADD', 'COALESCE', 'NCHAR', 'CHAR',
}


def check(cond, msg):
    if not cond:
        FAILS.append(msg)


def strip_comments(s):
    out, i, n = [], 0, len(s)
    while i < n:
        if s.startswith('/*', i):
            j = s.find('*/', i + 2)
            if j < 0:
                raise AssertionError('block comment khong dong tai offset %d' % i)
            out.append(' ')
            i = j + 2
        elif s.startswith('--', i):
            j = s.find('\n', i)
            i = n if j < 0 else j
        else:
            out.append(s[i])
            i += 1
    return ''.join(out)


def blank_strings(s):
    return re.sub(r"'(?:[^'\n]|'')*'", "''", s)


def batches(code):
    return re.split(r'(?im)^\s*GO\s*$', code)


def objects(code):
    """[(kind, name, body)] theo thu tu xuat hien."""
    out, pos = [], 0
    pat = re.compile(r'CREATE\s+OR\s+ALTER\s+(PROCEDURE|FUNCTION)\s+dbo\.(\w+)', re.I)
    while True:
        m = pat.search(code, pos)
        if not m:
            return out
        nxt = pat.search(code, m.end())
        out.append((m.group(1).upper(), m.group(2),
                    code[m.start():nxt.start() if nxt else len(code)]))
        pos = m.end()


def param_end(text):
    """Vi tri ket thuc phan tham so = dong 'AS' rieng."""
    m = re.search(r'\nAS\s*\n', text)
    return m.start() if m else 0


def sql09(s):
    return re.sub(r'[^A-Za-z0-9_ ]', '', s.encode('ascii', 'replace').decode('ascii'))


def main():
    sys.stdout.reconfigure(errors='replace')
    sql04 = io.open(ROOT / 'sql/04_NghiepVu_Nguoi2.sql', encoding='utf-8').read()
    sql06 = io.open(ROOT / 'sql/06_Smoke_Test_NghiepVu.sql', encoding='utf-8').read()

    # 1. Comment dong dung, dau file hop le.
    code04 = blank_strings(strip_comments(sql04))
    code06 = blank_strings(strip_comments(sql06))
    check(code04.lstrip().startswith('USE [TRAC_NGHIEM];'), '04: loi comment/dau file')
    check(code06.lstrip().startswith('USE [TRAC_NGHIEM];'), '06: loi comment/dau file')

    # 2. Dung 10 object (9 procedure + 1 TVF), dung ten, dung loai, co GO.
    objs = objects(code04)
    names = [o[1] for o in objs]
    check(len(names) == 10, '04: can dung 9 SP + 1 function = 10 object, dang co %d' % len(names))
    check(sorted(names) == sorted(EXPECTED),
          '04: object map sai. thieu=%s thua=%s' % (sorted(set(EXPECTED) - set(names)),
                                                   sorted(set(names) - set(EXPECTED))))
    check(len(names) == len(set(names)), '04: object trung ten')
    for kind, name, body in objs:
        want = 'FUNCTION' if name.startswith('fn_') else 'PROCEDURE'
        check(kind == want, '04: %s phai la %s' % (name, want))
        check(re.search(r'\nGO\b', body) is not None, '04: %s thieu GO' % name)

    by = {n: b for _, n, b in objs}
    check(sum(1 for k, _, _ in objs if k == 'FUNCTION') == 1,
          '04: chi duoc co dung 1 function (TVF)')

    # 3. Nghiep vu 5: INSERT vs UPDATE khong bi hoan doi.
    them, sua, xoa = by.get('sp_ThemCauHoi', ''), by.get('sp_SuaCauHoi', ''), by.get('sp_XoaCauHoi', '')
    check('INSERT INTO dbo.BODE' in them, '04: sp_ThemCauHoi phai INSERT')
    check('UPDATE dbo.BODE' not in them, '04: sp_ThemCauHoi khong duoc UPDATE')
    check('@CAUHOI' not in them, '04: sp_ThemCauHoi khong duoc dung @CAUHOI')
    check('SCOPE_IDENTITY' in them and 'CAUHOI_MOI' in them,
          '04: sp_ThemCauHoi phai tra CAUHOI_MOI')
    check(re.search(r'@MAGV\s+NCHAR\(8\)', them) is not None, '04: sp_ThemCauHoi phai nhan @MAGV')
    check(re.search(r'FROM dbo\.GIAOVIEN', them, re.I) is not None,
          '04: sp_ThemCauHoi phai kiem tra GIAOVIEN')
    check(re.search(r'FROM dbo\.MONHOC[^;]*DAXOA\s*=\s*0', them, re.I) is not None,
          '04: sp_ThemCauHoi phai kiem tra mon DAXOA = 0')

    check('UPDATE dbo.BODE' in sua, '04: sp_SuaCauHoi phai UPDATE')
    check('INSERT INTO dbo.BODE' not in sua, '04: sp_SuaCauHoi khong duoc INSERT')
    check(re.search(r'@CAUHOI\s+INT', sua) is not None, '04: sp_SuaCauHoi phai nhan @CAUHOI')
    check('BANGDIEM' in sua, '04: sp_SuaCauHoi phai bao ve lich su thi')
    upd = re.search(r'UPDATE dbo\.BODE(.*?)WHERE CAUHOI', sua, re.S)
    check(upd is not None and 'MAGV' not in upd.group(1), '04: sp_SuaCauHoi khong duoc doi MAGV')
    check(re.search(r'FROM dbo\.MONHOC[^;]*DAXOA\s*=\s*0', sua, re.I) is not None,
          '04: sp_SuaCauHoi phai kiem tra mon DAXOA = 0')
    check(re.search(r'@TRINHDO NOT IN', sua) is not None, '04: sp_SuaCauHoi phai validate trinh do')
    check(re.search(r'@DAP_AN NOT IN', sua) is not None, '04: sp_SuaCauHoi phai validate dap an')

    check('DELETE FROM dbo.BODE' in xoa, '04: sp_XoaCauHoi phai DELETE')
    check('BANGDIEM' in xoa, '04: sp_XoaCauHoi phai bao ve lich su thi')

    # 4. Loc mon da xoa trong thao tac cau hoi/de.
    for name in ('sp_LayDanhSachBoDe', 'fn_KiemTraSoLuongCauHoi',
                 'sp_KiemTraChiTietSoLuongDeThi', 'sp_LayDeThi'):
        check(re.search(r'DAXOA\s*=\s*0', by.get(name, ''), re.I) is not None,
              '04: %s phai loc mon DAXOA = 0' % name)

    # 5. Grading trust boundary.
    grad = by.get('sp_NopBaiVaChamDiem', '')
    check('@DANH_SACH_CAUHOI  NVARCHAR(MAX) = NULL' in grad,
          '04: giu default NULL cho @DANH_SACH_CAUHOI')
    check(re.search(r"IF @DANH_SACH_CAUHOI = N''", grad) is not None,
          '04: thieu chan NULL/rong cho @DANH_SACH_CAUHOI')
    check(re.search(r'CAST\(@SoCauDung AS FLOAT\) / @SOCAUTHI', grad) is not None,
          '04: cong thuc diem phai chia cho SOCAUTHI')
    check('TAIKHOAN' not in code04, '04: khong duoc dung TAIKHOAN')

    # 6. sp_LayDeThi kiem tra truoc khi boc de.
    deft = by.get('sp_LayDeThi', '')
    for token in ('@DaXoa = 1', 'BANGDIEM', 'LAN = 1', 'GIAOVIEN_DANGKY', 'MONHOC'):
        check(token in deft, '04: sp_LayDeThi thieu kiem tra %r' % token)

    # 7. Bien chua khai bao (bat loi "UPDATE ... WHERE CAUHOI = @CAUHOI").
    #    @ten ngay sau dau '.' la cot, khong phai bien.
    for kind, name, body in objs:
        text = strip_comments(body)
        known = set(x.lower() for x in re.findall(r'@(\w+)', text[:param_end(text)]))
        known |= set(x.lower() for x in re.findall(r'\bDECLARE\s+@(\w+)', text, re.I))
        # Nhieu bien: SELECT @a = ..., @b = ..., @c = ...
        for m in re.finditer(r'(?:SELECT|SET|EXEC|FETCH)\s+((?:@\w+\s*=\s*[^;]*?)(?=;|\n\s*\n|$))',
                             text, re.I | re.S):
            for v in re.findall(r'@(\w+)\s*=', m.group(1)):
                known.add(v.lower())
        for m in re.finditer(r'(?<![.\w])@(\w+)', text):
            v = m.group(1).lower()
            check(v in known or m.group(1).upper() in GLOBALS,
                  '04: %s dung bien chua khai bao @%s' % (name, m.group(1)))

    # 8. Smoke: ROLLBACK truoc THROW, khong lenh cam, tai lieu -b.
    tail = code06[code06.rindex('BEGIN CATCH'):]
    check('ROLLBACK TRANSACTION' in tail and 'THROW;' in tail
          and tail.index('ROLLBACK TRANSACTION') < tail.index('THROW;'),
          '06: CATCH phai ROLLBACK truoc THROW')
    check(code06.count('ROLLBACK TRANSACTION;') >= 2, '06: thieu ROLLBACK nhanh FATAL')
    for banned in ('DROP DATABASE', 'CREATE DATABASE', 'BACKUP DATABASE', 'RESTORE DATABASE'):
        check(banned not in code06.upper(), '06: chua lenh cam %s' % banned)
    check('-b' in sql06, '06: tai lieu phai nhac sqlcmd -b')

    # 9. Moi lenh cham diem phai truyen @DANH_SACH_CAUHOI.
    calls = re.findall(r'EXEC dbo\.sp_NopBaiVaChamDiem[\s\S]*?;', code06)
    check(len(calls) > 0, '06: khong thay lenh cham diem nao')
    for call in calls:
        check('@DANH_SACH_CAUHOI' in call,
              '06: lenh cham diem thieu @DANH_SACH_CAUHOI: %s' % ' '.join(call.split())[:90])

    # 10. Docs: so object dung, khong con claim cu.
    readme = io.open(ROOT / 'README.md', encoding='utf-8').read()
    doc = io.open(ROOT / 'docs/SP_TRA_CUU_NHANH.md', encoding='utf-8').read()
    for label, text in (('README', readme), ('SP_TRA_CUU_NHANH', doc)):
        check('Kết quả: 10/10 bước smoke PASS' not in text, '%s: con claim PASS cu' % label)
        check('SQL Server 2016+' not in text, '%s: con yeu cau 2016+ chua chinh xac' % label)
    check('9 SP + 1 function' in readme or '9 SP, 1 function' in readme,
          'README: phai ghi ro 9 SP + 1 function')
    check('9 SP + 1' in doc, 'SP_TRA_CUU_NHANH: phai ghi ro 9 SP o 04 + 1 function')
    check('18 SP' in doc and '27 SP' in doc,
          'SP_TRA_CUU_NHANH: phai ghi 18 SP o 01 + 9 SP o 04 = 27 SP + 1 function')

    if FAILS:
        for f in FAILS:
            print('[FAIL] ' + sql09(f))
        return 1
    print('[PASS] Offline structural checks OK (%d objects).' % len(EXPECTED))
    return 0


if __name__ == '__main__':
    sys.exit(main())
