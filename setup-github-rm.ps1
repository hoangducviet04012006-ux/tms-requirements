<#
.SYNOPSIS
    Khởi tạo tự động hệ thống Quản lý Yêu cầu (RM) cho dự án TMS trên GitHub.
.DESCRIPTION
    Tạo đầy đủ bộ Labels (Bảng 5.5), 3 Milestones (Bảng 5.6) và 19 Issues mẫu
    (3 NEED, 5 FEAT, 7 UC, 4 SUPL) trích xuất từ tài liệu TMS các buổi học trước,
    đồng thời tự động chèn Task List (- [ ] #<issue_number>) để liên kết Traceability.
.EXAMPLE
    .\setup-github-rm.ps1
    .\setup-github-rm.ps1 -Repo "hoangducviet04012006-ux/tms-requirements"
#>
param(
    [string]$Repo = "hoangducviet04012006-ux/tms-requirements"
)

$ErrorActionPreference = "Stop"
[Console]::InputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Step {
    param([string]$Message)
    Write-Host "`n=== $Message ===" -ForegroundColor Cyan
}

function Write-Utf8TempFile {
    param([string]$Content, [string]$Extension = ".txt")
    $path = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "tms_rm_" + [System.Guid]::NewGuid().ToString("N") + $Extension)
    [System.IO.File]::WriteAllText($path, $Content, $Utf8NoBom)
    return $path
}

function Invoke-Gh {
    param([string[]]$Arguments)
    $out = & gh @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Lệnh 'gh $($Arguments -join ' ')' thất bại (exit $LASTEXITCODE):`n$($out -join "`n")"
    }
    return ($out -join "`n").Trim()
}

# 0. Kiểm tra GitHub CLI và quyền đăng nhập
Write-Step "0. Kiểm tra GitHub CLI (gh) và trạng thái đăng nhập"
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "Không tìm thấy GitHub CLI (gh). Vui lòng cài đặt từ https://cli.github.com/ trước khi chạy script."
}
$null = Invoke-Gh @("auth", "status")
$null = Invoke-Gh @("repo", "view", $Repo, "--json", "name")
Write-Host "Đã kết nối repo: $Repo" -ForegroundColor Green

# 1. Tạo đầy đủ bộ Labels theo Bảng 5.5 (+ nhãn need cho Epic NEED)
Write-Step "1. Tạo bộ Labels theo Bảng 5.5"
$Labels = @(
    # Loại yêu cầu
    @{ Name = "feature";        Color = "0E8A16"; Desc = "FEAT — Tính năng sản phẩm" }
    @{ Name = "use-case";       Color = "1D76DB"; Desc = "UC — Ca sử dụng" }
    @{ Name = "non-functional"; Color = "F9D0C4"; Desc = "SUPL — Yêu cầu phi chức năng" }
    @{ Name = "bug";            Color = "D73A4A"; Desc = "Bug report" }
    @{ Name = "change-request"; Color = "B60205"; Desc = "CR — Yêu cầu thay đổi" }
    @{ Name = "need";           Color = "0052CC"; Desc = "NEED — Nhu cầu nghiệp vụ (Epic)" }
    # Mức NEED
    @{ Name = "NEED-01";        Color = "0B2E59"; Desc = "Tự động hóa đăng ký môn" }
    @{ Name = "NEED-02";        Color = "0B2E59"; Desc = "Minh bạch thông tin đào tạo" }
    @{ Name = "NEED-03";        Color = "0B2E59"; Desc = "Cảnh báo học vụ sớm" }
    # Ưu tiên
    @{ Name = "P0-Critical";    Color = "B60205"; Desc = "Must-have, blocker" }
    @{ Name = "P1-High";        Color = "D93F0B"; Desc = "Must-have (nhưng không blocker)" }
    @{ Name = "P2-Medium";      Color = "FBCA04"; Desc = "Should-have" }
    @{ Name = "P3-Low";         Color = "0E8A16"; Desc = "Could-have / Nice-to-have" }
    # Trạng thái
    @{ Name = "needs-analysis"; Color = "5319E7"; Desc = "Cần BA phân tích" }
    @{ Name = "ready-for-dev";  Color = "006B75"; Desc = "Đã sẵn sàng để dev code" }
    @{ Name = "in-progress";    Color = "FBCA04"; Desc = "Đang được thực hiện" }
    @{ Name = "blocked";        Color = "D73A4A"; Desc = "Bị chặn bởi dependency" }
    # FURPS+
    @{ Name = "FURPS-F";        Color = "BFDADC"; Desc = "Functionality" }
    @{ Name = "FURPS-U";        Color = "BFDADC"; Desc = "Usability" }
    @{ Name = "FURPS-R";        Color = "BFDADC"; Desc = "Reliability" }
    @{ Name = "FURPS-P";        Color = "BFDADC"; Desc = "Performance" }
    @{ Name = "FURPS-S";        Color = "BFDADC"; Desc = "Supportability" }
)

foreach ($lbl in $Labels) {
    $null = Invoke-Gh @("label", "create", $lbl.Name, "--repo", $Repo, "--color", $lbl.Color, "--description", $lbl.Desc, "--force")
    Write-Host "  [OK] Label: $($lbl.Name) (#$($lbl.Color))"
}

# 2. Tạo 3 Milestones theo Bảng 5.6
Write-Step "2. Tạo 3 Milestones theo Bảng 5.6"
$Milestones = @(
    @{
        Title = "Phase 1 - MVP"
        Desc  = "Tháng 1–4: NEED-01 + FEAT-01, FEAT-02, FEAT-04. UC cốt lõi: Đăng ký môn, Xếp TKB, Đăng nhập."
        Due   = "2027-04-30T23:59:59Z"
    }
    @{
        Title = "Phase 2 - Enhanced"
        Desc  = "Tháng 5–8: NEED-02 + FEAT-03. UC mở rộng: Tra cứu CTĐT, Xem lịch sử, Dashboard."
        Due   = "2027-08-31T23:59:59Z"
    }
    @{
        Title = "Phase 3 - Advanced"
        Desc  = "Tháng 9–12: NEED-03 + FEAT-05. UC nâng cao: Cảnh báo học vụ, Báo cáo phân tích, AI suggestions."
        Due   = "2027-12-31T23:59:59Z"
    }
)

$existingMilestonesRaw = Invoke-Gh @("api", "repos/$Repo/milestones?state=all&per_page=100")
$existingMilestones = if ($existingMilestonesRaw) { $existingMilestonesRaw | ConvertFrom-Json } else { @() }

foreach ($ms in $Milestones) {
    $found = $existingMilestones | Where-Object { $_.title -eq $ms.Title } | Select-Object -First 1
    $payload = @{
        title       = $ms.Title
        state       = "open"
        description = $ms.Desc
        due_on      = $ms.Due
    } | ConvertTo-Json -Depth 3
    $tmpJson = Write-Utf8TempFile -Content $payload -Extension ".json"
    try {
        if ($found) {
            $null = Invoke-Gh @("api", "--method", "PATCH", "repos/$Repo/milestones/$($found.number)", "--input", $tmpJson)
            Write-Host "  [UPDATED] Milestone: $($ms.Title) (#$($found.number))"
        } else {
            $created = Invoke-Gh @("api", "--method", "POST", "repos/$Repo/milestones", "--input", $tmpJson) | ConvertFrom-Json
            Write-Host "  [CREATED] Milestone: $($ms.Title) (#$($created.number))"
        }
    } finally {
        Remove-Item -LiteralPath $tmpJson -Force -ErrorAction SilentlyContinue
    }
}

# 3. Chuẩn bị danh sách Issues mẫu từ tài liệu TMS (NEED -> FEAT -> UC -> SUPL)
Write-Step "3. Tạo bộ Issues mẫu TMS và liên kết Traceability"

$IssueSpecs = @(
    # --- 3 NEEDs ---
    @{
        Key       = "NEED-01"
        Title     = "[NEED] NEED-01: Tự động hóa quy trình đăng ký môn học"
        Labels    = @("need", "NEED-01", "P0-Critical", "ready-for-dev")
        Milestone = "Phase 1 - MVP"
        ChildKeys = @("FEAT-01", "FEAT-02", "FEAT-04")
        Body      = @'
## NEED liên quan
- NEED ID: NEED-01
- Mô tả NEED: Phòng Đào tạo hiện mất trung bình 5 ngày làm việc mỗi học kỳ để xử lý đăng ký môn học thủ công cho 10.000 sinh viên (tỉ lệ sai sót ~3%) và mất 2–3 ngày xếp TKB thủ công; quy chế tín chỉ (tiên quyết, song hành, tối đa 24 tín chỉ/kỳ) chưa được kiểm tra tự động.

## Mục tiêu nghiệp vụ (SMART)
- Giảm thời gian xử lý đăng ký môn học từ **5 ngày** xuống **< 1 ngày**.
- Giảm tỉ lệ sai sót đăng ký từ **3%** xuống **< 0.1%**.
- Đạt tỉ lệ **≥ 90%** sinh viên đăng ký trực tuyến trong vòng 2 năm.

## Stakeholder được hưởng lợi
- Sinh viên (10.000 SV)
- Phòng Đào tạo & Ban Giám hiệu ICTU

## Các FEAT liên quan (Task List)
{{TASK_LIST}}

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Sinh viên đăng ký, hủy môn trực tuyến hoàn toàn mà không cần xếp hàng tại Phòng Đào tạo.
- [ ] Hệ thống tự động kiểm tra 100% điều kiện tiên quyết, song hành, sĩ số lớp và giới hạn tín chỉ.
'@
    }
    @{
        Key       = "NEED-02"
        Title     = "[NEED] NEED-02: Minh bạch hóa và đồng bộ thông tin đào tạo"
        Labels    = @("need", "NEED-02", "P1-High", "needs-analysis")
        Milestone = "Phase 2 - Enhanced"
        ChildKeys = @("FEAT-03")
        Body      = @'
## NEED liên quan
- NEED ID: NEED-02
- Mô tả NEED: Dữ liệu điểm số, học phí, chương trình đào tạo và thời khóa biểu hiện nằm rải rác trên nhiều file Excel và website khoa, gây lệch số liệu giữa bảng điểm web và bản in, khiến sinh viên không rõ tín chỉ còn nợ và giảng viên/BGH thiếu báo cáo kịp thời.

## Mục tiêu nghiệp vụ (SMART)
- Hợp nhất **100%** dữ liệu CTĐT, TKB, điểm số và học phí về một nguồn sự thật duy nhất (Single Source of Truth).
- Cho phép sinh viên, giảng viên, cố vấn học tập và Ban Giám hiệu tra cứu dữ liệu đồng bộ theo thời gian thực.

## Stakeholder được hưởng lợi
- Sinh viên, Giảng viên / Cố vấn học tập, Phòng Đào tạo, Ban Giám hiệu, Phụ huynh

## Các FEAT liên quan (Task List)
{{TASK_LIST}}

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Không còn sai lệch giữa dữ liệu điểm trên cổng web và báo cáo xuất cho Phòng Đào tạo.
- [ ] Sinh viên tra cứu được lộ trình môn học, môn tiên quyết và số tín chỉ còn nợ trong ≤ 3 giây.
'@
    }
    @{
        Key       = "NEED-03"
        Title     = "[NEED] NEED-03: Cảnh báo học vụ sớm và nhắc nhở đa kênh"
        Labels    = @("need", "NEED-03", "P2-Medium", "needs-analysis")
        Milestone = "Phase 3 - Advanced"
        ChildKeys = @("FEAT-05")
        Body      = @'
## NEED liên quan
- NEED ID: NEED-03
- Mô tả NEED: Hệ thống cũ chưa có cơ chế cảnh báo sớm (early warning) khi sinh viên nghỉ học nhiều hoặc điểm thấp, giảng viên phải tự tìm trong email, thông báo đổi lịch dán bảng tin thủ công, và sinh viên bị cảnh báo học vụ vẫn có thể đăng ký vượt quá 12 tín chỉ/học kỳ.

## Mục tiêu nghiệp vụ (SMART)
- Tự động phát hiện và phát cảnh báo học vụ trong vòng **24 giờ** kể từ khi chốt điểm/điểm danh.
- Ngăn chặn **100%** trường hợp sinh viên đang bị cảnh báo học vụ đăng ký vượt quá giới hạn **12 tín chỉ/học kỳ**.

## Stakeholder được hưởng lợi
- Sinh viên, Cố vấn học tập / Giảng viên, Phòng Đào tạo, Ban Giám hiệu

## Các FEAT liên quan (Task List)
{{TASK_LIST}}

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Hệ thống tự động tổng hợp danh sách sinh viên có nguy cơ học vụ và thông báo qua email/push notification.
- [ ] Có luồng cho phép sinh viên lập kế hoạch khắc phục và cố vấn học tập phê duyệt trực tuyến.
'@
    }

    # --- 5 FEATs ---
    @{
        Key       = "FEAT-01"
        Title     = "[FEAT] FEAT-01: Đăng ký môn học trực tuyến"
        Labels    = @("feature", "NEED-01", "P0-Critical", "ready-for-dev")
        Milestone = "Phase 1 - MVP"
        ParentKey = "NEED-01"
        DepKeys   = @("FEAT-04")
        ChildKeys = @("UC-DK-01", "UC-DK-02", "UC-DK-03", "SUPL-P-01", "SUPL-R-01", "SUPL-U-01")
        Body      = @'
## NEED liên quan
- NEED ID: NEED-01 (#{{REF:NEED-01}})
- Mô tả NEED: Tự động hóa đăng ký môn học, giảm thời gian xử lý từ 5 ngày xuống < 1 ngày và tỉ lệ sai sót < 0.1%.

## Mô tả FEAT
Cho phép sinh viên xem danh sách môn học được mở, đăng ký/hủy đăng ký trực tuyến và theo dõi lịch sử đăng ký. Hệ thống tự động kiểm tra điều kiện tiên quyết, song hành, sĩ số lớp, giới hạn tín chỉ (≤ 24 TC hoặc ≤ 12 TC nếu đang cảnh báo học vụ) và trùng lịch trước khi xác nhận.

## Stakeholder được hưởng lợi
- Sinh viên (Primary)
- Phòng Đào tạo (Secondary)

## Các UC & SUPL liên quan (Task List)
{{TASK_LIST}}

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Sinh viên thực hiện đăng ký và hủy môn trực tuyến theo thời gian quy định mà không cần tới Phòng Đào tạo.
- [ ] Hệ thống tự động kiểm tra 100% quy tắc tiên quyết, sĩ số và trùng lịch theo Decision Table.
- [ ] Đáp ứng hiệu năng ≤ 2 giây với 5.000 người dùng đồng thời (#{{REF:SUPL-P-01}}).

## Phân loại Kano
Performance — càng nhanh, càng mượt và kiểm tra chính xác, sinh viên và Phòng Đào tạo càng hài lòng.

## Phụ thuộc (Dependencies)
- Phụ thuộc vào #{{REF:FEAT-04}} (FEAT-04: Quản lý danh mục môn học và mở lớp học phần)
'@
    }
    @{
        Key       = "FEAT-02"
        Title     = "[FEAT] FEAT-02: Xếp thời khóa biểu tự động"
        Labels    = @("feature", "NEED-01", "P1-High", "needs-analysis")
        Milestone = "Phase 1 - MVP"
        ParentKey = "NEED-01"
        DepKeys   = @("FEAT-04")
        ChildKeys = @("UC-TKB-01", "SUPL-P-01")
        Body      = @'
## NEED liên quan
- NEED ID: NEED-01 (#{{REF:NEED-01}})
- Mô tả NEED: Giảm thời gian xếp thời khóa biểu thủ công của Phòng Đào tạo (hiện mất 2–3 ngày mỗi đợt) và loại bỏ xung đột phòng học/giảng viên.

## Mô tả FEAT
Cho phép cán bộ đào tạo thiết lập ràng buộc (phòng học, sức chứa, lịch bận giảng viên, ca học), kích hoạt thuật toán xếp TKB tự động, gửi giảng viên xác nhận/phản hồi, điều chỉnh và công bố TKB chính thức.

## Stakeholder được hưởng lợi
- Phòng Đào tạo (Primary)
- Giảng viên, Sinh viên (Secondary)

## Các UC & SUPL liên quan (Task List)
{{TASK_LIST}}

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Không có xung đột phòng học hoặc trùng lịch giảng viên (1 giảng viên không dạy 2 lớp cùng ca).
- [ ] Giảng viên xem và phản hồi lịch dự kiến trực tuyến trước khi công bố.

## Phân loại Kano
Basic / Performance — giảm mạnh công sức thủ công cho Phòng Đào tạo.

## Phụ thuộc (Dependencies)
- Phụ thuộc vào #{{REF:FEAT-04}} (FEAT-04: Quản lý danh mục môn học và mở lớp học phần)
'@
    }
    @{
        Key       = "FEAT-04"
        Title     = "[FEAT] FEAT-04: Quản lý danh mục môn học và mở lớp học phần"
        Labels    = @("feature", "NEED-01", "P0-Critical", "ready-for-dev")
        Milestone = "Phase 1 - MVP"
        ParentKey = "NEED-01"
        DepKeys   = @()
        ChildKeys = @("UC-MH-01")
        Body      = @'
## NEED liên quan
- NEED ID: NEED-01 (#{{REF:NEED-01}})
- Mô tả NEED: Chuẩn hóa dữ liệu môn học, điều kiện tiên quyết và quy trình đề xuất/phê duyệt mở lớp học phần (hiện mất 2 tuần qua 4 chữ ký thủ công).

## Mô tả FEAT
Quản lý danh mục môn học, cấu hình ràng buộc tiên quyết/song hành, và tự động hóa quy trình đề xuất — kiểm tra giảng viên đủ điều kiện — trình Trưởng khoa phê duyệt mở lớp học phần mới.

## Stakeholder được hưởng lợi
- Nhân viên Phòng Đào tạo (Primary)
- Trưởng khoa, Giảng viên (Secondary)

## Các UC & SUPL liên quan (Task List)
{{TASK_LIST}}

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Danh mục môn học và môn tiên quyết là nguồn dữ liệu chuẩn cho FEAT-01 và FEAT-02.
- [ ] Quy trình phê duyệt mở lớp có nhắc hạn tự động sau 7 ngày và xử lý quá hạn sau 14 ngày.

## Phân loại Kano
Basic — tính năng nền tảng bắt buộc trước khi đăng ký môn và xếp TKB hoạt động.

## Phụ thuộc (Dependencies)
- Không phụ thuộc FEAT khác (nền tảng cho #{{REF:FEAT-01}} và #{{REF:FEAT-02}}).
'@
    }
    @{
        Key       = "FEAT-03"
        Title     = "[FEAT] FEAT-03: Tra cứu chương trình đào tạo và kết quả học tập"
        Labels    = @("feature", "NEED-02", "P1-High", "needs-analysis")
        Milestone = "Phase 2 - Enhanced"
        ParentKey = "NEED-02"
        DepKeys   = @("FEAT-04")
        ChildKeys = @("UC-CT-01", "SUPL-U-01")
        Body      = @'
## NEED liên quan
- NEED ID: NEED-02 (#{{REF:NEED-02}})
- Mô tả NEED: Minh bạch hóa thông tin đào tạo, đồng bộ CTĐT, lộ trình môn học, tín chỉ tích lũy và bảng điểm trên một nền tảng thống nhất.

## Mô tả FEAT
Cung cấp giao diện trực quan cho sinh viên và cố vấn học tập tra cứu khung chương trình đào tạo, sơ đồ cây môn tiên quyết/song hành, số tín chỉ đã đạt/còn nợ và tiến độ học tập theo từng học kỳ.

## Stakeholder được hưởng lợi
- Sinh viên, Giảng viên / Cố vấn học tập (Primary)
- Phòng Đào tạo, Ban Giám hiệu (Secondary)

## Các UC & SUPL liên quan (Task List)
{{TASK_LIST}}

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Sinh viên xem được đầy đủ môn bắt buộc, tự chọn và trạng thái hoàn thành của từng môn.
- [ ] Hiển thị trực quan lộ trình môn tiên quyết để sinh viên năm nhất dễ lên kế hoạch học tập.

## Phân loại Kano
Basic — giải quyết trực tiếp nỗi đau thiếu định hướng của sinh viên.

## Phụ thuộc (Dependencies)
- Phụ thuộc vào #{{REF:FEAT-04}} (FEAT-04: Quản lý danh mục môn học)
'@
    }
    @{
        Key       = "FEAT-05"
        Title     = "[FEAT] FEAT-05: Cảnh báo học vụ sớm và báo cáo phân tích"
        Labels    = @("feature", "NEED-03", "P2-Medium", "needs-analysis")
        Milestone = "Phase 3 - Advanced"
        ParentKey = "NEED-03"
        DepKeys   = @("FEAT-01", "FEAT-03")
        ChildKeys = @("UC-CB-01", "SUPL-F-01")
        Body      = @'
## NEED liên quan
- NEED ID: NEED-03 (#{{REF:NEED-03}})
- Mô tả NEED: Tự động phát hiện sớm sinh viên có nguy cơ học vụ, thực thi quy chế giới hạn tín chỉ và cung cấp dashboard phân tích cho cố vấn/BGH.

## Mô tả FEAT
Theo dõi tự động GPA học kỳ, tỉ lệ chuyên cần và số tín chỉ nợ; kích hoạt cảnh báo sớm gửi đến sinh viên và cố vấn học tập; hỗ trợ lập/duyệt kế hoạch khắc phục và xuất báo cáo xu hướng học tập cho Ban Giám hiệu.

## Stakeholder được hưởng lợi
- Cố vấn học tập, Phòng Đào tạo, Ban Giám hiệu (Primary)
- Sinh viên (Secondary)

## Các UC & SUPL liên quan (Task List)
{{TASK_LIST}}

## Tiêu chí chấp nhận (Acceptance Criteria)
- [ ] Tự động gắn cờ cảnh báo học vụ và đồng bộ giới hạn ≤ 12 tín chỉ sang FEAT-01.
- [ ] Ban Giám hiệu xem được báo cáo thống kê tình hình học vụ theo khoa/khóa theo thời gian thực.

## Phân loại Kano
Delighter / Performance — nâng cao chất lượng quản trị đào tạo và giảm tỉ lệ bỏ học.

## Phụ thuộc (Dependencies)
- Phụ thuộc vào #{{REF:FEAT-01}} và #{{REF:FEAT-03}}
'@
    }

    # --- 7 UCs ---
    @{
        Key       = "UC-DK-01"
        Title     = "[UC] UC-DK-01: Sinh viên đăng ký môn học trực tuyến"
        Labels    = @("use-case", "NEED-01", "P0-Critical", "ready-for-dev")
        Milestone = "Phase 1 - MVP"
        ParentKey = "FEAT-01"
        Body      = @'
## User Story
**Là một** sinh viên,
**tôi muốn** chọn môn học từ danh sách lớp học phần được mở và đăng ký trực tuyến,
**để** tôi hoàn thành kế hoạch học tập học kỳ nhanh chóng mà không cần xếp hàng tại Phòng Đào tạo.

## FEAT liên quan
- FEAT ID: FEAT-01 (#{{REF:FEAT-01}} — Đăng ký môn học trực tuyến)
- NEED liên quan: NEED-01 (#{{REF:NEED-01}})

## Acceptance Criteria
- [ ] Given sinh viên đã đăng nhập trong thời gian mở cổng đăng ký, When mở màn hình Đăng ký môn học, Then hệ thống hiển thị danh sách lớp học phần đang mở kèm sĩ số còn trống.
- [ ] Given sinh viên chọn một lớp học phần, When nhấn "Đăng ký", Then hệ thống tự động kiểm tra môn tiên quyết, song hành, giới hạn tối đa 24 tín chỉ (hoặc 12 tín chỉ nếu đang cảnh báo học vụ) và trùng lịch.
- [ ] Given sinh viên thỏa mãn mọi điều kiện và lớp còn chỗ, When xác nhận đăng ký, Then hệ thống lưu đăng ký, cập nhật sĩ số real-time và gửi email xác nhận trong ≤ 5 phút.
- [ ] Given lớp học phần đã hết chỗ, When sinh viên chọn đưa vào danh sách chờ, Then hệ thống ghi nhận vị trí chờ và tự động đăng ký khi có sinh viên khác hủy.

## Main Flow (Happy Path)
1. Sinh viên đăng nhập và chọn chức năng "Đăng ký môn học".
2. Hệ thống lấy và hiển thị danh sách môn học/lớp học phần được mở trong học kỳ.
3. Sinh viên chọn lớp học phần và nhấn "Đăng ký".
4. Hệ thống kiểm tra điều kiện tiên quyết, giới hạn tín chỉ, sĩ số và trùng lịch.
5. Hệ thống xác nhận đăng ký thành công, cập nhật sĩ số lớp và gửi email xác nhận.

## Exception Flows
1. **Không đủ điều kiện tiên quyết / vượt hạn mức tín chỉ:** Hệ thống từ chối và hiển thị rõ môn tiên quyết còn thiếu hoặc hạn mức tín chỉ cho phép.
2. **Trùng lịch học:** Hệ thống cảnh báo khung giờ trùng và đề xuất các lớp học phần thay thế khác (nếu có).
3. **Hết chỗ:** Hệ thống đề xuất đưa sinh viên vào danh sách chờ (waitlist) và thông báo số thứ tự chờ.

## Pre-conditions
- Sinh viên đã đăng nhập thành công bằng mã số sinh viên.
- Đợt đăng ký môn học đang trong trạng thái mở.

## Post-conditions
- Học phần được ghi nhận vào thời khóa biểu của sinh viên; sĩ số lớp được cập nhật theo thời gian thực.

## Special Requirements (FURPS+)
- #{{REF:SUPL-P-01}} (Phản hồi ≤ 2 giây với 5.000 CCU)
- #{{REF:SUPL-R-01}} (Uptime ≥ 99.5% trong đợt đăng ký)
- #{{REF:SUPL-U-01}} (Sinh viên năm nhất hoàn thành ≤ 5 phút, tương thích mobile)
- #{{REF:SUPL-F-01}} (Chặn SV cảnh báo học vụ vượt 12 tín chỉ)
'@
    }
    @{
        Key       = "UC-DK-02"
        Title     = "[UC] UC-DK-02: Sinh viên hủy đăng ký môn học"
        Labels    = @("use-case", "NEED-01", "P0-Critical", "ready-for-dev")
        Milestone = "Phase 1 - MVP"
        ParentKey = "FEAT-01"
        Body      = @'
## User Story
**Là một** sinh viên,
**tôi muốn** hủy đăng ký một lớp học phần đã chọn trong thời gian cho phép,
**để** điều chỉnh kế hoạch học tập và nhường chỗ cho sinh viên khác.

## FEAT liên quan
- FEAT ID: FEAT-01 (#{{REF:FEAT-01}} — Đăng ký môn học trực tuyến)
- NEED liên quan: NEED-01 (#{{REF:NEED-01}})

## Acceptance Criteria
- [ ] Given sinh viên đang trong thời hạn cho phép rút/hủy học phần, When xác nhận hủy môn, Then hệ thống xóa học phần khỏi danh sách đã đăng ký và giảm sĩ số lớp.
- [ ] Given lớp học phần vừa có sinh viên hủy đang có danh sách chờ, When giao dịch hủy hoàn tất, Then hệ thống tự động đăng ký cho sinh viên đầu danh sách chờ và gửi email thông báo.
- [ ] Given thao tác hủy làm tổng số tín chỉ xuống dưới ngưỡng tối thiểu quy định (trừ học kỳ cuối), When sinh viên nhấn hủy, Then hệ thống hiển thị cảnh báo yêu cầu xác nhận hoặc chặn theo quy chế.

## Main Flow (Happy Path)
1. Sinh viên mở danh sách các môn học đã đăng ký trong học kỳ.
2. Sinh viên chọn môn muốn hủy và nhấn "Hủy đăng ký".
3. Hệ thống kiểm tra thời hạn hủy và ràng buộc số tín chỉ tối thiểu/học phí.
4. Sinh viên xác nhận thao tác hủy trên hộp thoại xác nhận.
5. Hệ thống cập nhật hủy đăng ký, tăng số chỗ trống và kích hoạt xử lý danh sách chờ (nếu có).

## Exception Flows
1. **Quá thời hạn hủy môn:** Hệ thống vô hiệu hóa nút hủy và thông báo thời hạn đã kết thúc.
2. **Dưới ngưỡng tín chỉ tối thiểu hoặc đã phát sinh khóa học phí:** Hệ thống từ chối hủy trực tuyến và hướng dẫn liên hệ Phòng Đào tạo.

## Pre-conditions
- Sinh viên đã đăng nhập và có ít nhất 1 học phần đã đăng ký trong học kỳ hiện tại.

## Post-conditions
- Học phần bị hủy khỏi TKB sinh viên; chỗ trống được giải phóng hoặc cấp cho người đầu danh sách chờ.

## Special Requirements (FURPS+)
- #{{REF:SUPL-P-01}} (Cập nhật sĩ số real-time, đảm bảo tính nhất quán giao dịch tránh race condition)
'@
    }
    @{
        Key       = "UC-DK-03"
        Title     = "[UC] UC-DK-03: Sinh viên xem lịch sử đăng ký môn học"
        Labels    = @("use-case", "NEED-01", "P2-Medium", "needs-analysis")
        Milestone = "Phase 2 - Enhanced"
        ParentKey = "FEAT-01"
        Body      = @'
## User Story
**Là một** sinh viên,
**tôi muốn** xem lại toàn bộ lịch sử đăng ký và hủy môn qua các học kỳ,
**để** đối chiếu minh bạch khi có thắc mắc về học phí hoặc trạng thái ghi danh.

## FEAT liên quan
- FEAT ID: FEAT-01 (#{{REF:FEAT-01}} — Đăng ký môn học trực tuyến)
- NEED liên quan: NEED-01 (#{{REF:NEED-01}})

## Acceptance Criteria
- [ ] Given sinh viên đã đăng nhập, When chọn mục "Lịch sử đăng ký", Then hệ thống hiển thị danh sách thao tác đăng ký/hủy theo từng học kỳ kèm thời gian thực hiện và trạng thái.
- [ ] Given sinh viên lọc theo học kỳ hoặc trạng thái (Thành công / Đã hủy / Đang chờ), When áp dụng bộ lọc, Then bảng dữ liệu cập nhật trong ≤ 2 giây.
- [ ] Sinh viên có thể xuất phiếu xác nhận kết quả đăng ký học phần theo học kỳ.

## Main Flow (Happy Path)
1. Sinh viên truy cập mục "Lịch sử đăng ký môn học".
2. Hệ thống tải danh sách các đợt/học kỳ sinh viên từng thao tác.
3. Sinh viên chọn học kỳ cần tra cứu.
4. Hệ thống hiển thị chi tiết mã môn, tên lớp, số tín chỉ, timestamp thao tác và trạng thái cuối cùng.

## Exception Flows
1. **Sinh viên năm nhất chưa có lịch sử đăng ký:** Hệ thống hiển thị thông báo thân thiện kèm nút chuyển tới màn hình Đăng ký môn học.

## Pre-conditions
- Sinh viên đã đăng nhập hợp lệ vào hệ thống TMS.

## Post-conditions
- Sinh viên xem hoặc tải về lịch sử giao dịch đăng ký chính xác.

## Special Requirements (FURPS+)
- #{{REF:SUPL-U-01}} (Hiển thị rõ ràng trên cả trình duyệt máy tính và điện thoại)
'@
    }
    @{
        Key       = "UC-TKB-01"
        Title     = "[UC] UC-TKB-01: Cán bộ đào tạo thiết lập ràng buộc và xếp TKB tự động"
        Labels    = @("use-case", "NEED-01", "P1-High", "needs-analysis")
        Milestone = "Phase 1 - MVP"
        ParentKey = "FEAT-02"
        Body      = @'
## User Story
**Là một** cán bộ Phòng Đào tạo,
**tôi muốn** thiết lập các ràng buộc về phòng học, giảng viên, ca học và kích hoạt xếp TKB tự động,
**để** rút ngắn thời gian lập lịch từ 2–3 ngày thủ công xuống còn vài giờ mà không bị trùng lịch.

## FEAT liên quan
- FEAT ID: FEAT-02 (#{{REF:FEAT-02}} — Xếp thời khóa biểu tự động)
- NEED liên quan: NEED-01 (#{{REF:NEED-01}})

## Acceptance Criteria
- [ ] Cán bộ đào tạo cấu hình được danh sách phòng học, sức chứa và lịch bận của giảng viên trước khi chạy thuật toán.
- [ ] TKB được sinh tự động đảm bảo 0% xung đột cứng (trùng phòng, trùng giảng viên, vượt sức chứa phòng).
- [ ] Giảng viên nhận được thông báo TKB dự kiến và có thể gửi yêu cầu điều chỉnh trước khi Phòng Đào tạo nhấn "Công bố TKB".

## Main Flow (Happy Path)
1. Cán bộ đào tạo chọn học kỳ và rà soát danh sách lớp học phần đã được phê duyệt mở.
2. Cán bộ nhập/cập nhật ràng buộc phòng học, thiết bị và khung giờ ưu tiên.
3. Cán bộ kích hoạt chức năng "Xếp thời khóa biểu tự động".
4. Hệ thống sinh phương án TKB tối ưu và gửi thông báo để giảng viên xác nhận/phản hồi.
5. Cán bộ xử lý phản hồi điều chỉnh (nếu có) và công bố TKB chính thức cho toàn trường.

## Exception Flows
1. **Không tìm thấy nghiệm thỏa mãn 100% ràng buộc:** Hệ thống liệt kê các lớp chưa xếp được kèm nguyên nhân (thiếu phòng sức chứa lớn/trùng giờ giảng viên) để cán bộ nới lỏng ràng buộc mềm.

## Pre-conditions
- Danh sách lớp học phần mở và phân công giảng dạy trong học kỳ đã được duyệt (#{{REF:FEAT-04}}).

## Post-conditions
- TKB học kỳ được lưu và công bố cho sinh viên và giảng viên tra cứu.

## Special Requirements (FURPS+)
- #{{REF:SUPL-P-01}} (Quá trình sinh TKB cho toàn trường ~10.000 SV hoàn tất trong ≤ 5 phút)
'@
    }
    @{
        Key       = "UC-MH-01"
        Title     = "[UC] UC-MH-01: Đề xuất và phê duyệt mở lớp môn học mới"
        Labels    = @("use-case", "NEED-01", "P1-High", "needs-analysis")
        Milestone = "Phase 1 - MVP"
        ParentKey = "FEAT-04"
        Body      = @'
## User Story
**Là một** nhân viên Phòng Đào tạo,
**tôi muốn** tạo đề xuất mở lớp môn học mới và trình Trưởng khoa phê duyệt trực tuyến,
**để** loại bỏ quy trình 4 chữ ký giấy mất 2 tuần và đảm bảo chỉ mở lớp khi đủ điều kiện giảng dạy.

## FEAT liên quan
- FEAT ID: FEAT-04 (#{{REF:FEAT-04}} — Quản lý danh mục môn học và mở lớp học phần)
- NEED liên quan: NEED-01 (#{{REF:NEED-01}})

## Acceptance Criteria
- [ ] Hệ thống kiểm tra tự động xem môn học đã tồn tại trong CTĐT chưa và có giảng viên đủ điều kiện giảng dạy hay không.
- [ ] Trưởng khoa có 3 lựa chọn xử lý: Phê duyệt, Từ chối (bắt buộc nhập lý do) hoặc Yêu cầu chỉnh sửa.
- [ ] Nếu sau 7 ngày Trưởng khoa chưa phản hồi, hệ thống tự động gửi nhắc nhở; nếu sau 14 ngày vẫn không phản hồi, đề xuất tự động chuyển sang từ chối.

## Main Flow (Happy Path)
1. Nhân viên Phòng Đào tạo nhập thông tin đề xuất mở lớp môn học mới.
2. Hệ thống kiểm tra môn học trong CTĐT và kiểm tra giảng viên đủ điều kiện dạy.
3. Hệ thống gửi yêu cầu phê duyệt tới Trưởng khoa phụ trách.
4. Trưởng khoa xem xét và nhấn "Phê duyệt".
5. Hệ thống lưu lớp học phần vào danh mục mở lớp và gửi thông báo cho Phòng Đào tạo.

## Exception Flows
1. **Môn học chưa tồn tại trong CTĐT:** Hệ thống yêu cầu nhập đầy đủ đề cương môn học trước khi gửi trình duyệt.
2. **Không có giảng viên đủ điều kiện:** Hệ thống từ chối đề xuất ngay và gửi thông báo lý do.
3. **Trưởng khoa yêu cầu chỉnh sửa / quá hạn 14 ngày:** Trả lại đề xuất kèm ghi chú hoặc tự động từ chối sau timer 14 ngày (kèm nhắc nhở ở ngày thứ 7).

## Pre-conditions
- Nhân viên Phòng Đào tạo và Trưởng khoa đã đăng nhập đúng phân quyền.

## Post-conditions
- Lớp học phần mới được tạo ở trạng thái sẵn sàng cho việc xếp TKB và đăng ký môn học.

## Special Requirements (FURPS+)
- Ghi nhận đầy đủ audit log người tạo, người phê duyệt và mốc thời gian xử lý.
'@
    }
    @{
        Key       = "UC-CT-01"
        Title     = "[UC] UC-CT-01: Sinh viên tra cứu chương trình đào tạo và lộ trình môn học"
        Labels    = @("use-case", "NEED-02", "P1-High", "needs-analysis")
        Milestone = "Phase 2 - Enhanced"
        ParentKey = "FEAT-03"
        Body      = @'
## User Story
**Là một** sinh viên (đặc biệt là sinh viên năm nhất),
**tôi muốn** xem chương trình đào tạo, lộ trình môn tiên quyết và số tín chỉ còn nợ trên web/điện thoại,
**để** chủ động lập kế hoạch học tập đúng tiến độ mà không phải tự cộng tay hay tìm file trên nhiều website khoa.

## FEAT liên quan
- FEAT ID: FEAT-03 (#{{REF:FEAT-03}} — Tra cứu chương trình đào tạo và kết quả học tập)
- NEED liên quan: NEED-02 (#{{REF:NEED-02}})

## Acceptance Criteria
- [ ] Hiển thị cây/bảng chương trình đào tạo theo khóa học và chuyên ngành của sinh viên.
- [ ] Đánh dấu trực quan trạng thái từng môn: Đã qua, Đang học, Chưa học, Chưa đủ điều kiện tiên quyết.
- [ ] Tổng hợp chính xác số tín chỉ đã tích lũy, số tín chỉ bắt buộc/tự chọn còn thiếu so với chuẩn tốt nghiệp.

## Main Flow (Happy Path)
1. Sinh viên đăng nhập và chọn mục "Chương trình đào tạo & Lộ trình".
2. Hệ thống truy xuất khung CTĐT theo khóa/ngành và đối chiếu với bảng điểm tích lũy của sinh viên.
3. Hệ thống hiển thị lộ trình môn học theo từng học kỳ kèm mối liên hệ tiên quyết/song hành.
4. Sinh viên chọn một môn cụ thể để xem đề cương tóm tắt và các môn cần học trước.

## Exception Flows
1. **Sinh viên học song ngành hoặc chuyển ngành:** Hệ thống cho phép chọn chuyển đổi giữa các khung CTĐT được gán cho tài khoản.

## Pre-conditions
- Sinh viên đã đăng nhập; dữ liệu CTĐT và điểm các học kỳ trước đã được đồng bộ.

## Post-conditions
- Sinh viên nắm rõ danh sách môn cần học và điều kiện tiên quyết ở kỳ kế tiếp.

## Special Requirements (FURPS+)
- #{{REF:SUPL-U-01}} (Giao diện responsive trên smartphone)
'@
    }
    @{
        Key       = "UC-CB-01"
        Title     = "[UC] UC-CB-01: Tự động phát hiện và gửi cảnh báo học vụ sớm"
        Labels    = @("use-case", "NEED-03", "P2-Medium", "needs-analysis")
        Milestone = "Phase 3 - Advanced"
        ParentKey = "FEAT-05"
        Body      = @'
## User Story
**Là một** Cố vấn học tập / Cán bộ Phòng Đào tạo,
**tôi muốn** hệ thống tự động rà soát kết quả học tập, gửi cảnh báo học vụ và theo dõi kế hoạch khắc phục của sinh viên,
**để** hỗ trợ kịp thời cho sinh viên có nguy cơ bỏ học và áp dụng đúng giới hạn tín chỉ khi đăng ký môn.

## FEAT liên quan
- FEAT ID: FEAT-05 (#{{REF:FEAT-05}} — Cảnh báo học vụ sớm và báo cáo phân tích)
- NEED liên quan: NEED-03 (#{{REF:NEED-03}})

## Acceptance Criteria
- [ ] Cuối mỗi học kỳ (hoặc mốc giữa kỳ), hệ thống tự động kiểm tra ngưỡng GPA và số tín chỉ nợ theo quy chế đào tạo.
- [ ] Khi phát hiện sinh viên thuộc diện cảnh báo học vụ, hệ thống gửi thông báo đồng thời cho sinh viên và Cố vấn học tập qua email/hệ thống.
- [ ] Sinh viên có thể gửi kế hoạch khắc phục học tập trực tuyến để Cố vấn học tập phê duyệt.
- [ ] Trạng thái cảnh báo tự động kích hoạt giới hạn tối đa 12 tín chỉ trong #{{REF:UC-DK-01}} ở học kỳ tiếp theo.

## Main Flow (Happy Path)
1. Hệ thống chạy tác vụ kiểm tra điều kiện học vụ dựa trên điểm số và chuyên cần.
2. Hệ thống xác định danh sách sinh viên đạt ngưỡng cảnh báo (mức 1, mức 2).
3. Hệ thống gửi cảnh báo tới sinh viên và Cố vấn học tập, đồng thời cập nhật cờ hạn mức 12 tín chỉ.
4. Sinh viên phản hồi và lập kế hoạch khắc phục học tập trên hệ thống.
5. Cố vấn học tập xem xét và phê duyệt kế hoạch khắc phục.

## Exception Flows
1. **Sinh viên bị cảnh báo 2 lần liên tiếp:** Hệ thống đánh dấu trạng thái đặc biệt "Nguy cơ buộc thôi học" và chuyển danh sách lên Hội đồng xét duyệt Phòng Đào tạo.

## Pre-conditions
- Dữ liệu điểm học kỳ đã được khóa và xác thực.

## Post-conditions
- Danh sách cảnh báo được lưu vết đầy đủ; hạn mức tín chỉ của sinh viên được đồng bộ sang phân hệ đăng ký môn.

## Special Requirements (FURPS+)
- #{{REF:SUPL-F-01}} (Chặn 100% trường hợp SV cảnh báo học vụ đăng ký vượt 12 tín chỉ)
'@
    }

    # --- 4 SUPLs ---
    @{
        Key       = "SUPL-P-01"
        Title     = "[SUPL] SUPL-P-01: Hiệu năng — Phản hồi ≤ 2 giây với 5.000 người dùng đồng thời"
        Labels    = @("non-functional", "FURPS-P", "NEED-01", "P0-Critical", "ready-for-dev")
        Milestone = "Phase 1 - MVP"
        Body      = @'
## Loại SUPL
Performance (`FURPS-P`)

## FEAT liên quan
- FEAT-01 (#{{REF:FEAT-01}}): Đăng ký môn học trực tuyến
- FEAT-02 (#{{REF:FEAT-02}}): Xếp thời khóa biểu tự động
- UC-DK-01 (#{{REF:UC-DK-01}}): Sinh viên đăng ký môn học trực tuyến

## Mô tả
Hệ thống phải phản hồi trong **≤ 2 giây** đối với các thao tác tra cứu danh sách môn và xác nhận đăng ký khi có tối đa **5.000 người dùng đồng thời (CCU)** trong giờ cao điểm mở cổng đăng ký môn học.

## Acceptance Criteria
- [ ] Kiểm thử hiệu năng bằng JMeter với kịch bản 5.000 CCU: thời gian phản hồi trung bình **≤ 2 giây**, percentile 95 (p95) **≤ 3 giây**, tỉ lệ lỗi request **< 0.1%**.
- [ ] Kiểm thử tải bắt buộc được thực hiện trước mỗi đợt mở đăng ký môn học chính thức.

## Cách kiểm thử
- Chạy JMeter script `tests/performance/registration-load-test.jmx` trên môi trường staging có cấu hình tương đương production.
'@
    }
    @{
        Key       = "SUPL-R-01"
        Title     = "[SUPL] SUPL-R-01: Độ tin cậy — Uptime ≥ 99.5% trong giờ hành chính và đợt đăng ký"
        Labels    = @("non-functional", "FURPS-R", "NEED-01", "P1-High", "needs-analysis")
        Milestone = "Phase 1 - MVP"
        Body      = @'
## Loại SUPL
Reliability (`FURPS-R`)

## FEAT liên quan
- FEAT-01 (#{{REF:FEAT-01}}): Đăng ký môn học trực tuyến
- UC-DK-01 (#{{REF:UC-DK-01}}): Sinh viên đăng ký môn học trực tuyến

## Mô tả
Hệ thống TMS phải đảm bảo tính sẵn sàng (uptime) đạt **≥ 99.5%** trong giờ hành chính (07:00–18:00) và **≥ 99.9%** trong các tuần cao điểm đăng ký môn học, tránh tình trạng sập hệ thống lúc 8h sáng như hệ thống cũ năm 2010.

## Acceptance Criteria
- [ ] Thời gian gián đoạn ngoài kế hoạch không vượt quá 3.6 giờ/tháng; có cơ chế phân luồng đăng ký theo khóa/ca và hàng đợi chống quá tải.
- [ ] Cơ chế backup tự động hàng ngày với RPO ≤ 1 giờ và RTO ≤ 30 phút.

## Cách kiểm thử
- Giám sát uptime liên tục bằng health-check probe và diễn tập failover/khôi phục dữ liệu định kỳ trên staging.
'@
    }
    @{
        Key       = "SUPL-U-01"
        Title     = "[SUPL] SUPL-U-01: Khả dụng — Sinh viên năm nhất hoàn thành đăng ký ≤ 5 phút trên web và mobile"
        Labels    = @("non-functional", "FURPS-U", "NEED-01", "P1-High", "needs-analysis")
        Milestone = "Phase 1 - MVP"
        Body      = @'
## Loại SUPL
Usability (`FURPS-U`)

## FEAT liên quan
- FEAT-01 (#{{REF:FEAT-01}}): Đăng ký môn học trực tuyến
- FEAT-03 (#{{REF:FEAT-03}}): Tra cứu chương trình đào tạo và kết quả học tập
- UC-DK-01 (#{{REF:UC-DK-01}}), UC-CT-01 (#{{REF:UC-CT-01}})

## Mô tả
Sinh viên năm nhất chưa từng sử dụng hệ thống có thể hoàn thành việc tìm và đăng ký một học kỳ môn học trong **≤ 5 phút** mà không cần tài liệu hướng dẫn trực tiếp; giao diện hiển thị chuẩn trên cả desktop và trình duyệt điện thoại (mobile-first).

## Acceptance Criteria
- [ ] Usability test với tối thiểu 10 sinh viên năm nhất: ≥ 90% hoàn thành tác vụ đăng ký trong ≤ 5 phút.
- [ ] Giao diện đạt điểm Lighthouse Accessibility/Responsive ≥ 90 trên màn hình di động (375px).

## Cách kiểm thử
- Thực hiện kiểm thử khả dụng (Usability Testing) theo kịch bản chuẩn với nhóm sinh viên năm nhất trước khi phát hành MVP.
'@
    }
    @{
        Key       = "SUPL-F-01"
        Title     = "[SUPL] SUPL-F-01: Tuân thủ quy chế — Tự động chặn SV cảnh báo học vụ đăng ký vượt 12 tín chỉ"
        Labels    = @("non-functional", "FURPS-F", "NEED-03", "P0-Critical", "needs-analysis")
        Milestone = "Phase 3 - Advanced"
        Body      = @'
## Loại SUPL
Functionality / Compliance (`FURPS-F`)

## FEAT liên quan
- FEAT-01 (#{{REF:FEAT-01}}): Đăng ký môn học trực tuyến
- FEAT-05 (#{{REF:FEAT-05}}): Cảnh báo học vụ sớm và báo cáo phân tích
- UC-DK-01 (#{{REF:UC-DK-01}}), UC-CB-01 (#{{REF:UC-CB-01}})

## Mô tả
Tuân thủ quy chế đào tạo tín chỉ của Bộ GD&ĐT và ICTU: hệ thống phải tự động chặn 100% giao dịch đăng ký môn nếu sinh viên đang thuộc diện cảnh báo học vụ và tổng số tín chỉ đăng ký vượt quá **12 tín chỉ** (hoặc vượt **24 tín chỉ** đối với sinh viên bình thường).

## Acceptance Criteria
- [ ] Mọi yêu cầu đăng ký vượt hạn mức tín chỉ quy chế bị chặn ở tầng API/backend (không chỉ ẩn ở giao diện) và trả về thông báo lỗi rõ ràng.
- [ ] Không có sai lệch tuân thủ quy chế khi kiểm tra nhật ký đăng ký (Conformance Checking).

## Cách kiểm thử
- Bộ integration test tự động kiểm thử các boundary cases (12 vs 13 tín chỉ cho SV cảnh báo; 24 vs 25 tín chỉ cho SV bình thường).
'@
    }
)

# Lấy danh sách issues hiện có để tránh tạo trùng lặp khi chạy lại
$existingIssuesRaw = Invoke-Gh @("issue", "list", "--repo", $Repo, "--state", "all", "--limit", "200", "--json", "number,title")
$existingIssues = if ($existingIssuesRaw) { $existingIssuesRaw | ConvertFrom-Json } else { @() }

$IssueNumbers = @{}
$IssueTitles = @{}

foreach ($spec in $IssueSpecs) {
    $IssueTitles[$spec.Key] = $spec.Title
    $found = $existingIssues | Where-Object { $_.title -eq $spec.Title } | Select-Object -First 1
    if ($found) {
        $IssueNumbers[$spec.Key] = [int]$found.number
        Write-Host "  [EXISTS] #$($found.number) $($spec.Title)" -ForegroundColor Yellow
        continue
    }

    $tmpBody = Write-Utf8TempFile -Content "Đang khởi tạo liên kết traceability..." -Extension ".md"
    try {
        $args = @(
            "issue", "create",
            "--repo", $Repo,
            "--title", $spec.Title,
            "--milestone", $spec.Milestone,
            "--body-file", $tmpBody
        )
        foreach ($lbl in $spec.Labels) {
            $args += @("--label", $lbl)
        }
        $url = Invoke-Gh $args
        if ($url -match "/issues/(\d+)$") {
            $num = [int]$Matches[1]
            $IssueNumbers[$spec.Key] = $num
            Write-Host "  [CREATED] #$num $($spec.Title)" -ForegroundColor Green
        } else {
            throw "Không đọc được số issue từ output: $url"
        }
    } finally {
        Remove-Item -LiteralPath $tmpBody -Force -ErrorAction SilentlyContinue
    }
}

# 4. Cập nhật nội dung & chèn Task List Traceability với đúng số #issue_number thực tế
Write-Step "4. Cập nhật nội dung chi tiết & liên kết Task List Traceability"

foreach ($spec in $IssueSpecs) {
    $body = $spec.Body

    # Thay thế placeholder {{REF:KEY}} bằng số issue thực tế
    foreach ($k in $IssueNumbers.Keys) {
        $body = $body.Replace("{{REF:$k}}", "$($IssueNumbers[$k])")
    }

    # Tạo Task List cho NEED và FEAT từ ChildKeys
    if ($spec.ContainsKey("ChildKeys") -and $spec.ChildKeys.Count -gt 0) {
        $taskLines = @()
        foreach ($childKey in $spec.ChildKeys) {
            if ($IssueNumbers.ContainsKey($childKey)) {
                $taskLines += "- [ ] #$($IssueNumbers[$childKey]) $($IssueTitles[$childKey])"
            }
        }
        $body = $body.Replace("{{TASK_LIST}}", ($taskLines -join "`n"))
    }

    $tmpBody = Write-Utf8TempFile -Content $body -Extension ".md"
    try {
        $issueNum = $IssueNumbers[$spec.Key]
        $null = Invoke-Gh @("issue", "edit", "$issueNum", "--repo", $Repo, "--body-file", $tmpBody)
        Write-Host "  [LINKED] #$issueNum ($($spec.Key))" -ForegroundColor Cyan
    } finally {
        Remove-Item -LiteralPath $tmpBody -Force -ErrorAction SilentlyContinue
    }
}

Write-Step "Hoàn tất thiết lập GitHub RM cho dự án TMS!"
Write-Host "Repository: https://github.com/$Repo/issues" -ForegroundColor Green
Write-Host "Tổng số issues đã đồng bộ: $($IssueNumbers.Count) (3 NEED, 5 FEAT, 7 UC, 4 SUPL)" -ForegroundColor Green
