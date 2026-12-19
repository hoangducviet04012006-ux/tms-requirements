# TMS — Hệ thống Quản lý Đào tạo (ICTU)

Repository quản lý yêu cầu (Requirements Management) cho dự án **Hệ thống Quản lý Đào tạo (Training Management System — TMS)** của Trường Đại học Công nghệ Thông tin và Truyền thông (ICTU) bằng **GitHub Issues & Projects**.

---

## Thông tin dự án

- **Môn học:** Phân tích và Quản lý Yêu cầu (AMS331)
- **Hệ thống:** TMS — Hệ thống Quản lý Đào tạo (ICTU)
- **Phạm vi phục vụ:** ~10.000 sinh viên, 500 giảng viên và cán bộ Phòng Đào tạo
- **Thời gian:** 12 tháng | **Ngân sách dự kiến:** 2 tỉ đồng
- **Team:** 12 người (3 BA, 5 Dev, 2 QA, 1 PO, 1 RE Lead)
- **Mô hình phát triển:** Hybrid (`Upfront Planning` cho `NEED`/`FEAT` + `Agile/Scrum` cho `UC`/`SUPL`)

---

## Cấu trúc quản lý yêu cầu

### 1. Phân cấp yêu cầu (Requirements Pyramid → GitHub)

| Tầng tháp | Biểu diễn trên GitHub | Mô tả |
|---|---|---|
| **NEED** (Nhu cầu nghiệp vụ) | **Milestone** + **Epic Issue** (label `need` + `NEED-01/02/03`) | Bài toán nghiệp vụ và mục tiêu SMART từ các bên liên quan |
| **FEAT** (Tính năng sản phẩm) | **Epic Issue** với label `feature` + Task List | Nhóm chức năng hệ thống cần có để giải quyết `NEED` |
| **UC** (Ca sử dụng / User Story) | **Issue** với label `use-case` | Kịch bản tương tác chi tiết giữa Actor và Hệ thống |
| **SUPL** (Yêu cầu bổ sung) | **Issue** với label `non-functional` + `FURPS-*` | Yêu cầu phi chức năng (FURPS+) và ràng buộc tuân thủ có metric đo lường |

### 2. Tổng quan NEED & Lộ trình Phases (Milestones)

| Milestone | Thời gian | NEED | FEAT trọng tâm |
|---|---|---|---|
| **Phase 1 - MVP** | Tháng 1–4 | `NEED-01`: Tự động hóa đăng ký môn học | `FEAT-01` (Đăng ký môn học trực tuyến), `FEAT-02` (Xếp TKB tự động), `FEAT-04` (Quản lý danh mục môn học & mở lớp) |
| **Phase 2 - Enhanced** | Tháng 5–8 | `NEED-02`: Minh bạch thông tin đào tạo | `FEAT-03` (Tra cứu CTĐT, lộ trình môn học & kết quả học tập), lịch sử đăng ký, dashboard |
| **Phase 3 - Advanced** | Tháng 9–12 | `NEED-03`: Cảnh báo học vụ sớm | `FEAT-05` (Cảnh báo học vụ sớm, kiểm tra quy chế tín chỉ & báo cáo phân tích) |

### 3. Trạng thái yêu cầu (GitHub Projects — Kanban 6 cột)

| Cột Projects | Ý nghĩa |
|---|---|
| **Backlog** | Yêu cầu đã ghi nhận, chưa được ưu tiên cho sprint hiện tại |
| **In Analysis** | BA đang phân tích nghiệp vụ, làm rõ với stakeholder |
| **Specified** | Đã có Acceptance Criteria, Main/Exception Flows rõ ràng, sẵn sàng cho Dev |
| **In Development** | Developer đang triển khai code (có branch / PR liên kết) |
| **In Review** | QA đang kiểm thử, PR đang được review |
| **Done** | Đã hoàn thành, đã merge và kiểm chứng |

---

## Quy tắc Traceability

1. **Top-down (NEED → FEAT → UC/SUPL):**
   - Mỗi Epic `NEED` chứa Task List liên kết đến các `FEAT` con.
   - Mỗi Epic `FEAT` chứa Task List (`- [ ] #<issue_number>`) liên kết đến tất cả `UC` và `SUPL` con để GitHub tự động cập nhật tiến độ khi các issue con hoàn thành.
2. **Bottom-up (UC/SUPL → FEAT → NEED):**
   - Mỗi `UC` issue **bắt buộc** ghi rõ trường `- FEAT ID: FEAT-XX (#<issue_number>)` trong phần `## FEAT liên quan` và gắn label `NEED-XX`.
   - Workflow `.github/workflows/check-traceability.yml` tự động quét vào **09:00 thứ Hai hàng tuần** (và hỗ trợ chạy tay qua `workflow_dispatch`) để phát hiện `UC` nào chưa liên kết `FEAT ID:`.
3. **Code & Pull Request (UC/SUPL → Code/Test):**
   - Mỗi commit và Pull Request (PR) **phải** mention ít nhất 1 issue (ví dụ: `Closes #...`).
   - Khi PR được merge vào `main`, workflow `.github/workflows/auto-close-issue.yml` sẽ tự động đóng các issue được tham chiếu qua keyword `Closes/Fixes/Resolves #...`.

---

## Cấu trúc thư mục repository

```text
.github/
├── ISSUE_TEMPLATE/
│   ├── feature-request.md    # Mẫu tạo Epic FEAT / NEED
│   ├── user-story.md         # Mẫu tạo User Story / Use Case (UC)
│   ├── bug-report.md         # Mẫu báo cáo lỗi (BUG)
│   ├── change-request.md     # Mẫu đề xuất thay đổi yêu cầu (CR)
│   └── config.yml            # Cấu hình trang tạo Issue mới (tắt blank issue)
└── workflows/
    ├── label-issue.yml       # Tự động gán label khi issue mới được mở
    ├── auto-close-issue.yml  # Tự động đóng issue khi PR merge có Closes #...
    └── check-traceability.yml# Kiểm tra UC thiếu FEAT ID: định kỳ thứ Hai 9h sáng
setup-github-rm.ps1           # Script PowerShell (Windows) khởi tạo Labels, Milestones & Issues mẫu
setup-github-rm.sh            # Script Bash (Linux/macOS/Git Bash) tương đương
tms-rm-data.json              # Dữ liệu chuẩn hóa (UTF-8) cho Labels, Milestones và bộ Issues mẫu TMS
```

---

## Liên kết nhanh

- [Kanban Board (GitHub Projects)](https://github.com/hoangducviet04012006-ux/tms-requirements/projects/1)
- [Tạo Issue mới từ Template](https://github.com/hoangducviet04012006-ux/tms-requirements/issues/new/choose)
- [Traceability Matrix (Wiki)](https://github.com/hoangducviet04012006-ux/tms-requirements/wiki/Traceability)
- [Thảo luận quy trình RE (Discussions)](https://github.com/hoangducviet04012006-ux/tms-requirements/discussions)
- [GitHub Actions Workflows](https://github.com/hoangducviet04012006-ux/tms-requirements/actions)
- [Danh sách Labels](https://github.com/hoangducviet04012006-ux/tms-requirements/labels)
- [Danh sách Milestones](https://github.com/hoangducviet04012006-ux/tms-requirements/milestones)

---

## Khởi tạo tự động với GitHub CLI (`gh`)

Sau khi đăng nhập `gh auth login`, chạy script tương ứng với hệ điều hành để tạo toàn bộ Labels (Bảng 5.5), 3 Milestones (Bảng 5.6) và bộ Issues mẫu TMS kèm liên kết Task List traceability:

- **Trên Windows (PowerShell):**
  ```powershell
  .\setup-github-rm.ps1
  ```
- **Trên Linux / macOS / Git Bash:**
  ```bash
  chmod +x setup-github-rm.sh
  ./setup-github-rm.sh
  ```
