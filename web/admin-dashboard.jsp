<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ page import="com.paperwise.model.User" %>
<%@ page import="com.paperwise.model.Paper" %>
<%@ page import="com.paperwise.model.PaperRequest" %>
<%@ page import="com.paperwise.model.PaperComment" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.time.LocalDateTime" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<%
    User loggedInUser = (User) session.getAttribute("loggedInUser");
    if (loggedInUser == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }

    @SuppressWarnings("unchecked")
    List<Paper> papers = (List<Paper>) request.getAttribute("papers");

    @SuppressWarnings("unchecked")
    List<PaperRequest> requests = (List<PaperRequest>) request.getAttribute("requests");
    @SuppressWarnings("unchecked")
    Map<Integer, List<PaperComment>> commentsMap = (Map<Integer, List<PaperComment>>) request.getAttribute("commentsMap");

    int totalStudents    = request.getAttribute("totalStudents")    != null ? (int) request.getAttribute("totalStudents")    : 0;
    int totalUsefulMarks = request.getAttribute("totalUsefulMarks") != null ? (int) request.getAttribute("totalUsefulMarks") : 0;
    int pendingCount     = request.getAttribute("pendingRequestsCount") != null ? (int) request.getAttribute("pendingRequestsCount") : 0;
    int easyCount        = request.getAttribute("easyCount")   != null ? (int) request.getAttribute("easyCount")   : 0;
    int mediumCount      = request.getAttribute("mediumCount") != null ? (int) request.getAttribute("mediumCount") : 0;
    int hardCount        = request.getAttribute("hardCount")   != null ? (int) request.getAttribute("hardCount")   : 0;
    int totalDiff        = easyCount + mediumCount + hardCount;
    int easyPct   = totalDiff > 0 ? (int) Math.round(easyCount   * 100.0 / totalDiff) : 0;
    int mediumPct = totalDiff > 0 ? (int) Math.round(mediumCount * 100.0 / totalDiff) : 0;
    int hardPct   = totalDiff > 0 ? (int) Math.round(hardCount   * 100.0 / totalDiff) : 0;

    String username = loggedInUser.getUsername();
    String initials = username.length() >= 2
        ? username.substring(0, 2).toUpperCase()
        : username.toUpperCase();

    DateTimeFormatter dtf = DateTimeFormatter.ofPattern("MMM dd, yyyy");
    String currentMonthYear = java.time.format.DateTimeFormatter.ofPattern("MMM yyyy")
        .format(java.time.LocalDate.now());
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Dashboard - PaperWise</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/paperwise.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/resources/css/admin-theme.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/resources/css/admin-responsive.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/resources/tabler-icons/css/tabler-icons.min.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/resources/fontawesome/css/all.min.css">
    <script>
        (function(){
            var saved = localStorage.getItem('paperwise-theme');
            if (!saved) {
                saved = window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
            }
            document.documentElement.setAttribute('data-theme', saved);
        })();
    </script>
    <script src="${pageContext.request.contextPath}/js/paperwise.js" defer></script>
    <script src="${pageContext.request.contextPath}/resources/js/theme-toggle.js" defer></script>
    <style>
        *, *::before, *::after { margin: 0; padding: 0; box-sizing: border-box; }

        body {
            font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: var(--bg-body);
            color: var(--text-primary);
            min-height: 100vh;
            display: flex;
            transition: background 0.3s, color 0.3s;
        }

        /* ═══════════════════════════════════════
           SIDEBAR
        ═══════════════════════════════════════ */
        .sidebar {
            width: 220px;
            flex-shrink: 0;
            background: var(--bg-sidebar);
            display: flex;
            flex-direction: column;
            position: fixed;
            top: 0;
            left: 0;
            height: 100vh;
            overflow-y: auto;
            z-index: 100;
            border-right: 1px solid var(--border-color);
            transition: background 0.3s, border-color 0.3s, left 0.3s ease;
        }

        /* Logo */
        .sidebar-logo {
            display: flex;
            align-items: center;
            gap: 10px;
            padding: 20px 18px 16px;
            border-bottom: 1px solid rgba(255,255,255,0.08);
        }
        .logo-sq {
            width: 34px; height: 34px;
            background: rgba(255,255,255,0.12);
            border-radius: 8px;
            display: flex; align-items: center; justify-content: center;
            flex-shrink: 0;
        }
        .logo-sq i { font-size: 15px; color: #fff; margin: 0; }
        .logo-text { display: flex; flex-direction: column; }
        .logo-text .app-name  { font-size: 16px; font-weight: 700; color: #fff; line-height: 1.2; }
        .logo-text .app-sub   { font-size: 10px; color: rgba(255,255,255,0.4); }

        /* Nav */
        .nav-section { padding: 14px 0 4px; }
        .nav-label {
            font-size: 10px;
            color: rgba(255,255,255,0.3);
            letter-spacing: 0.8px;
            text-transform: uppercase;
            padding: 0 18px 6px;
        }
        .nav-item {
            display: flex;
            align-items: center;
            gap: 10px;
            padding: 9px 14px;
            margin: 1px 8px;
            border-radius: 8px;
            font-size: 13px;
            color: rgba(255,255,255,0.55);
            text-decoration: none;
            cursor: pointer;
            transition: background 0.15s, color 0.15s;
            position: relative;
            letter-spacing: 0.01em;
        }
        .nav-item i { font-size: 14px; margin: 0; width: 16px; text-align: center; flex-shrink: 0; }
        .nav-item:hover  { background: rgba(255,255,255,0.06); color: rgba(255,255,255,0.85); }
        .nav-item.active { background: rgba(255,255,255,0.13); color: #fff; font-weight: 500; }
        .nav-badge {
            margin-left: auto;
            background: #e53e3e;
            color: #fff;
            font-size: 10px;
            border-radius: 10px;
            padding: 1px 6px;
            font-weight: 600;
        }

        /* Sidebar bottom */
        .sidebar-bottom {
            margin-top: auto;
            border-top: 1px solid rgba(255,255,255,0.08);
            padding: 12px 8px;
        }
        .user-row {
            display: flex;
            align-items: center;
            gap: 9px;
            padding: 6px 10px 10px;
        }
        .avatar {
            width: 32px; height: 32px;
            background: rgba(255,255,255,0.15);
            border-radius: 50%;
            display: flex; align-items: center; justify-content: center;
            font-size: 11px; font-weight: 700; color: #fff;
            flex-shrink: 0;
        }
        .user-meta .u-name { font-size: 12px; font-weight: 700; color: #fff; }
        .user-meta .u-role { font-size: 10px; color: rgba(255,255,255,0.35); }
        .logout-btn {
            display: flex;
            align-items: center;
            gap: 8px;
            width: 100%;
            padding: 8px 14px;
            margin: 0 0;
            border-radius: 8px;
            background: none;
            border: none;
            cursor: pointer;
            font-size: 13px;
            color: rgba(255,100,100,0.7);
            transition: background 0.15s, color 0.15s;
            text-align: left;
        }
        .logout-btn i { font-size: 13px; margin: 0; }
        .logout-btn:hover { background: rgba(255,80,80,0.1); color: #ff6b6b; }

        /* ═══════════════════════════════════════
           MAIN CONTENT
        ═══════════════════════════════════════ */
        .main {
            margin-left: 220px;
            flex: 1;
            display: flex;
            flex-direction: column;
            min-height: 100vh;
            min-width: 0;
        }

        /* Top bar */
        .topbar {
            background: var(--topbar-bg);
            height: 56px;
            padding: 0 24px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            border-bottom: 1px solid var(--border-color);
            flex-shrink: 0;
            transition: background 0.3s, border-color 0.3s;
        }
        .topbar-title {
            font-size: 18px;
            font-weight: 700;
            letter-spacing: -0.3px;
            color: var(--text-primary);
        }
        .topbar-right { display: flex; align-items: center; gap: 10px; }
        /* date-chip, pw-dark-toggle, bell-btn styles moved to topbar-actions.jspf */

        /* ── NOTIFICATION DROPDOWN ── */
        .notif-dropdown { display: none; position: absolute; top: calc(100% + 8px); right: 0;
                          width: 320px; background: var(--bg-card); border: 1px solid var(--border-color);
                          border-radius: 14px; box-shadow: var(--shadow-lg);
                          z-index: 9998; overflow: hidden; }
        .notif-dropdown.open { display: block; }
        .notif-header { display: flex; align-items: center; justify-content: space-between;
                        padding: 12px 16px; border-bottom: 1px solid var(--border-color); }
        .notif-header-title { font-size: 13px; font-weight: 700; color: var(--text-primary); }
        .notif-mark-all { font-size: 11.5px; color: var(--primary); background: none; border: none;
                          cursor: pointer; font-family: inherit; padding: 0; }
        .notif-mark-all:hover { text-decoration: underline; }
        .notif-list { max-height: 340px; overflow-y: auto; }
        .notif-item { display: flex; align-items: flex-start; gap: 10px;
                      padding: 10px 16px; border-bottom: 1px solid var(--border-faint);
                      text-decoration: none; cursor: pointer; transition: background .15s;
                      width: 100%; text-align: left; border: none; font-family: inherit; }
        .notif-item:last-child { border-bottom: none; }
        .notif-item.unread { background: var(--notif-unread-bg); }
        .notif-item:hover { background: var(--border-faint); }
        .notif-icon { width: 30px; height: 30px; border-radius: 50%; background: var(--notif-icon-bg);
                      display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
        .notif-icon i { font-size: 13px; color: var(--notif-icon-color); margin: 0; }
        .notif-msg { font-size: 12.5px; color: var(--text-primary); line-height: 1.4; flex: 1; }
        .notif-time { font-size: 10.5px; color: var(--text-muted); margin-top: 3px; }
        .notif-empty { text-align: center; padding: 28px 16px; color: var(--text-muted);
                       font-size: 12.5px; }

        /* Content area */
        .content { padding: 1.6rem 2rem; flex: 1; }

        /* Alerts */
        .alert-success {
            background: var(--success-bg);
            border: 1px solid var(--success-border);
            color: var(--success-text);
            border-radius: 8px; padding: 10px 14px; margin-bottom: 16px;
            font-size: 13px; display: flex; align-items: center; gap: 8px;
        }
        .alert-error {
            background: var(--danger-bg);
            border: 1px solid var(--danger-border);
            color: var(--danger-text);
            border-radius: 8px; padding: 10px 14px; margin-bottom: 16px;
            font-size: 13px; display: flex; align-items: center; gap: 8px;
        }
        .alert-success i, .alert-error i { font-size: 13px; margin: 0; flex-shrink: 0; }

        /* ═══════════════════════════════════════
           STAT CARDS
        ═══════════════════════════════════════ */
        .stats-grid {
            display: grid;
            grid-template-columns: repeat(4, 1fr);
            gap: 14px;
            margin-bottom: 20px;
        }
        .stat-card {
            background: var(--bg-card);
            border-radius: 14px;
            padding: 1.2rem 1.4rem;
            border: 1px solid var(--border-color);
            display: flex;
            align-items: center;
            gap: 14px;
            box-shadow: 0 1px 4px rgba(15,39,68,0.06);
            transition: background 0.3s, border-color 0.3s, box-shadow 0.3s;
        }
        .stat-icon {
            width: 36px; height: 36px;
            border-radius: 10px;
            display: flex; align-items: center; justify-content: center;
            flex-shrink: 0;
        }
        .stat-icon i { font-size: 15px; margin: 0; }
        .stat-icon.blue   { background: var(--stat-icon-blue-bg); color: var(--stat-icon-blue-text); }
        .stat-icon.green  { background: var(--stat-icon-green-bg); color: var(--stat-icon-green-text); }
        .stat-icon.orange { background: var(--stat-icon-orange-bg); color: var(--stat-icon-orange-text); }
        .stat-icon.pink   { background: var(--stat-icon-pink-bg); color: var(--stat-icon-pink-text); }
        .stat-body .stat-num   { font-size: 26px; font-weight: 700; color: var(--text-primary); line-height: 1.1; letter-spacing: -0.5px; }
        .stat-body .stat-label { font-size: 12.5px; color: var(--text-muted); margin-top: 2px; letter-spacing: 0.01em; }

        /* ═══════════════════════════════════════
           PAPERS TABLE SECTION
        ═══════════════════════════════════════ */
        .section-card {
            background: var(--bg-card);
            border-radius: 16px;
            border: 1px solid var(--border-color);
            overflow: hidden;
            margin-bottom: 20px;
            box-shadow: 0 1px 4px rgba(15,39,68,0.06);
            transition: background 0.3s, border-color 0.3s, box-shadow 0.3s;
        }
        .section-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 1.1rem 1.4rem;
            border-bottom: 1px solid var(--border-color);
        }
        .section-header-left { display: flex; align-items: center; gap: 8px; }
        .section-title { font-size: 14.5px; font-weight: 700; color: var(--text-primary); }
        .count-pill {
            font-size: 11px;
            padding: 3px 9px;
            border-radius: 20px;
            font-weight: 500;
        }
        .count-pill.indigo { background: var(--badge-indigo-bg); color: var(--badge-indigo-text); }
        .count-pill.amber  { background: var(--badge-amber-bg); color: var(--badge-amber-text); }

        .btn-upload {
            display: inline-flex;
            align-items: center;
            gap: 5px;
            background: #1a3a5c;
            color: #fff;
            border: none;
            border-radius: 8px;
            padding: 7px 14px;
            font-size: 12px;
            font-weight: 500;
            text-decoration: none;
            cursor: pointer;
            transition: background 0.15s;
        }
        .btn-upload i { font-size: 11px; margin: 0; }
        .btn-upload:hover { background: #0d2a45; }

        /* Table */
        .data-table { width: 100%; border-collapse: collapse; }
        .data-table thead tr { background: var(--table-th-bg); }
        .data-table th {
            font-size: 11px;
            color: var(--text-muted);
            text-transform: uppercase;
            letter-spacing: 0.06em;
            padding: 0.8rem 1.1rem;
            text-align: left;
            border-bottom: 1px solid var(--border-color);
            font-weight: 600;
        }
        .data-table td {
            padding: 1rem 1.1rem;
            border-bottom: 1px solid var(--border-faint);
            font-size: 13.5px;
            line-height: 1.5;
            color: var(--table-td-text);
        }
        .data-table tbody tr:last-child td { border-bottom: none; }
        .data-table tbody tr:hover td { background: var(--table-hover-bg); }
        .td-subject { font-weight: 600; color: var(--text-primary); }

        .code-pill { background: var(--badge-code-bg); color: var(--badge-code-text); font-size: 11.5px; border-radius: 6px; padding: 3px 8px; font-weight: 500; border: 1px solid var(--badge-code-border); }
        .year-pill  { background: var(--badge-year-bg); color: var(--badge-year-text); font-size: 11.5px; border-radius: 6px; padding: 3px 8px; font-weight: 500; border: 1px solid var(--badge-year-border); }

        .diff-badge, .status-pill {
            font-size: 11.5px;
            font-weight: 600;
            border-radius: 20px;
            padding: 3px 10px;
            display: inline-flex;
            align-items: center;
            gap: 4px;
        }
        .diff-easy, .s-completed {
            background: #f0fdf4 !important;
            color: #15803d !important;
            border: 1px solid #bbf7d0 !important;
        }
        .diff-medium, .s-pending {
            background: #fffbeb !important;
            color: #92400e !important;
            border: 1px solid #fde68a !important;
        }
        .diff-hard, .s-rejected {
            background: #fef2f2 !important;
            color: #991b1b !important;
            border: 1px solid #fecaca !important;
        }
        .s-completed {
            background: #f5f3ff !important;
            color: #5b21b6 !important;
            border: 1px solid #ddd6fe !important;
        }
        .diff-none {
            background: #f9fafb !important;
            color: #6b7280 !important;
            border: 1px solid #e5e7eb !important;
        }

        .action-btns { display: flex; gap: 5px; flex-wrap: wrap; }
        .act-btn {
            display: inline-flex;
            align-items: center;
            gap: 4px;
            padding: 5px 10px;
            border-radius: 8px;
            font-size: 11px;
            font-weight: 500;
            border: none;
            cursor: pointer;
            text-decoration: none;
            transition: opacity 0.15s;
        }
        .act-btn i { font-size: 10px; margin: 0; }
        .act-btn:hover { opacity: 0.82; }
        .act-view     { background: var(--info-bg); color: var(--info-text); }
        .act-download { background: var(--success-bg-dark); color: var(--success-text-dark); }
        .act-edit     { background: var(--warning-bg); color: var(--warning-text); }
        .act-delete   { background: var(--danger-bg-dark); color: var(--danger-text-dark); }

        /* Empty state */
        .empty-state {
            text-align: center;
            padding: 48px 20px;
            color: #9ca3af;
        }
        .empty-state i { font-size: 40px; margin: 0 0 12px; display: block; }
        .empty-state p { font-size: 13px; }

        /* ═══════════════════════════════════════
           BOTTOM TWO-PANEL ROW
        ═══════════════════════════════════════ */
        .bottom-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 12px;
        }

        /* Recent requests */
        .req-row {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 10px 14px;
            border-bottom: 1px solid var(--border-faint);
        }
        .req-row:last-child { border-bottom: none; }
        .req-left .req-subject { font-size: 12px; color: var(--table-td-text); font-weight: 500; }
        .req-left .req-meta    { font-size: 11px; color: var(--text-muted); margin-top: 2px; }

        /* Difficulty breakdown */
        .diff-row { padding: 10px 18px; border-bottom: 1px solid var(--border-faint); }
        .diff-row:last-child { border-bottom: none; }
        .diff-row-header {
            display: flex;
            justify-content: space-between;
            font-size: 12px;
            color: var(--table-td-text);
            margin-bottom: 6px;
        }
        .diff-row-header span:last-child { color: var(--text-muted); font-size: 11px; }
        .progress-track {
            background: var(--btn-bg);
            height: 8px;
            border-radius: 6px;
            overflow: hidden;
            transition: background 0.3s;
        }
        .progress-fill { height: 100%; border-radius: 6px; transition: width 0.4s ease; }
        .fill-easy   { background: #1d9e75; }
        .fill-medium { background: #e97c30; }
        .fill-hard   { background: #e53e3e; }

        /* Hamburger Menu Toggler */
        .menu-toggle {
            display: none;
        }

        /* ═══════════════════════════════════════
           RESPONSIVE DESIGN & MOBILE LAYOUTS
        ═══════════════════════════════════════ */
        @media (max-width: 1024px) {
            .stats-grid {
                grid-template-columns: repeat(2, 1fr);
            }
        }

        @media (max-width: 768px) {
            body {
                flex-direction: column;
            }
            .sidebar {
                position: fixed;
                left: -220px;
                top: 0;
                bottom: 0;
                z-index: 9999;
                box-shadow: 4px 0 15px rgba(0, 0, 0, 0.25);
            }
            .sidebar.open {
                left: 0;
            }
            .topbar {
                padding: 0 16px;
            }
            .menu-toggle {
                display: block !important;
            }
            .stats-grid {
                grid-template-columns: 1fr;
            }
            .bottom-grid {
                grid-template-columns: 1fr;
            }
            .section-card {
                margin-bottom: 16px;
            }
            .data-table-container {
                width: 100%;
                overflow-x: auto;
                -webkit-overflow-scrolling: touch;
            }
        }
    
.pw-toast-container {
  position: fixed;
  bottom: 24px;
  right: 24px;
  z-index: 9999;
  display: flex;
  flex-direction: column;
  gap: 10px;
  pointer-events: none;
}

.pw-toast {
  background: var(--bg-sidebar);
  color: #fff;
  border-radius: 12px;
  padding: 12px 18px;
  font-size: 13.5px;
  font-weight: 500;
  font-family: inherit;
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 260px;
  max-width: 380px;
  box-shadow: var(--shadow-lg);
  opacity: 0;
  transform: translateY(16px) scale(0.97);
  transition: all 0.3s cubic-bezier(0.16,1,0.3,1);
  pointer-events: auto;
}

.pw-toast.show {
  opacity: 1;
  transform: translateY(0) scale(1);
}

.pw-toast.success .pw-toast-icon { color: var(--success); }
.pw-toast.error .pw-toast-icon   { color: var(--danger); }
.pw-toast.info .pw-toast-icon    { color: var(--info); }
.pw-toast.warning .pw-toast-icon { color: var(--warning); }

.pw-toast-icon { font-size: 18px; flex-shrink: 0; }
.pw-toast-msg  { flex: 1; line-height: 1.4; }
.pw-toast-close {
  background: none;
  border: none;
  color: rgba(255,255,255,0.5);
  cursor: pointer;
  font-size: 16px;
  padding: 0;
  display: flex;
  align-items: center;
  flex-shrink: 0;
  transition: color 0.15s;
}
.pw-toast-close:hover { color: #fff; }
</style>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/resources/css/ui-consistency.css">
</head>
<body>

<!-- ═══════════════════════════════════════════════════
     SIDEBAR
═══════════════════════════════════════════════════ -->
<nav class="sidebar">
    <div class="sidebar-logo">
        <div class="logo-sq"><i class="fa-solid fa-book-open"></i></div>
        <div class="logo-text">
            <span class="app-name">PaperWise</span>
            <span class="app-sub">Admin Panel</span>
        </div>
    </div>

    <div class="nav-section">
        <p class="nav-label">MAIN</p>
        <a href="${pageContext.request.contextPath}/adminDashboard" class="nav-item active">
            <i class="ti ti-layout-dashboard"></i> Dashboard
        </a>
        <a href="${pageContext.request.contextPath}/allPapers" class="nav-item">
            <i class="ti ti-files"></i> All Papers
        </a>
        <a href="${pageContext.request.contextPath}/uploadPaper" class="nav-item">
            <i class="ti ti-upload"></i> Upload Paper
        </a>
    </div>

    <div class="nav-section">
        <p class="nav-label">MANAGE</p>
        <a href="${pageContext.request.contextPath}/adminRequests" class="nav-item">
            <i class="ti ti-inbox"></i> Requests
            <% if (pendingCount > 0) { %>
                <span class="nav-badge"><%= pendingCount %></span>
            <% } %>
        </a>
        <a href="${pageContext.request.contextPath}/students" class="nav-item">
            <i class="ti ti-users"></i> Students
        </a>
        <a href="${pageContext.request.contextPath}/analytics" class="nav-item">
            <i class="ti ti-chart-bar"></i> Analytics
        </a>
        <a href="${pageContext.request.contextPath}/announcements" class="nav-item">
            <i class="fa-solid fa-bullhorn"></i> Announcements
        </a>
        <a href="${pageContext.request.contextPath}/examSchedule" class="nav-item">
            <i class="fa-solid fa-calendar"></i> Exam Schedule
        </a>
    </div>

    <div class="sidebar-bottom">
        <div class="user-row">
            <div class="avatar"><%= initials %></div>
            <div class="user-meta">
                <div class="u-name"><%= username %></div>
                <div class="u-role">Administrator</div>
            </div>
        </div>
        <form action="${pageContext.request.contextPath}/logout" method="post">
            <button type="submit" class="logout-btn">
                <i class="fa-solid fa-right-from-bracket"></i> Logout
            </button>
        </form>
    </div>
</nav>

<!-- ═══════════════════════════════════════════════════
     MAIN CONTENT
═══════════════════════════════════════════════════ -->
<div class="main">

    <!-- Top bar -->
    <div class="topbar">
        <div style="display: flex; align-items: center; gap: 12px;">
            <button type="button" class="menu-toggle" onclick="toggleSidebar()" style="background: none; border: none; font-size: 20px; cursor: pointer; color: var(--text-primary); display: none; align-items: center; justify-content: center; padding: 4px;">
                <i class="ti ti-menu-2"></i>
            </button>
            <span class="topbar-title">Dashboard Overview</span>
        </div>
        <div class="topbar-right">
            <%@ include file="/WEB-INF/includes/topbar-actions.jspf" %>
            <% if (request.getAttribute("unreadCount") != null) { %>
                <div class="notif-dropdown" id="notifDropdown">
                    <div class="notif-header">
                        <span class="notif-header-title">Notifications</span>
                        <%
                        @SuppressWarnings("unchecked")
                        java.util.List<com.paperwise.model.Notification> adminNotificationsList =
                            (java.util.List<com.paperwise.model.Notification>) request.getAttribute("notificationsList");
                        if (adminNotificationsList == null) adminNotificationsList = new java.util.ArrayList<>();
                        %>
                        <% if (!adminNotificationsList.isEmpty()) { %>
                        <form action="${pageContext.request.contextPath}/notifications" method="post" style="margin:0;">
                            <input type="hidden" name="action" value="markAllRead">
                            <button type="submit" class="notif-mark-all">Mark all read</button>
                        </form>
                        <% } %>
                    </div>
                    <div class="notif-list">
                        <% if (adminNotificationsList.isEmpty()) { %>
                        <div class="notif-empty">No notifications yet</div>
                        <% } else { for (com.paperwise.model.Notification n : adminNotificationsList) { %>
                        <form action="${pageContext.request.contextPath}/notifications" method="post" style="margin:0;">
                            <input type="hidden" name="action" value="markRead">
                            <input type="hidden" name="id" value="<%= n.getId() %>">
                            <input type="hidden" name="link" value="<%= n.getLink() != null ? n.getLink() : "" %>">
                            <button type="submit" class="notif-item <%= n.isRead() ? "" : "unread" %>">
                                <div class="notif-icon"><i class="fa-solid fa-bell" style="font-size:12px;color:#2563eb;"></i></div>
                                <div>
                                    <div class="notif-msg"><%= n.getMessage() %></div>
                                    <div class="notif-time"><%= n.getRelativeTime() %></div>
                                </div>
                            </button>
                        </form>
                        <% } } %>
                    </div>
                </div>
            <% } %>
        </div><!-- close notif-wrap -->
        </div><!-- close topbar-right -->
    </div><!-- close topbar -->

    <!-- Content -->
    <div class="content">

        <%-- Flash messages --%>
        <!-- Stat cards -->
        <div class="stats-grid">
            <div class="stat-card">
                <div class="stat-icon blue"><i class="ti ti-files"></i></div>
                <div class="stat-body">
                    <div class="stat-num"><%= papers != null ? papers.size() : 0 %></div>
                    <div class="stat-label">Total Papers</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon green"><i class="ti ti-users"></i></div>
                <div class="stat-body">
                    <div class="stat-num"><%= totalStudents %></div>
                    <div class="stat-label">Total Students</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon orange"><i class="ti ti-clipboard-list"></i></div>
                <div class="stat-body">
                    <div class="stat-num"><%= pendingCount %></div>
                    <div class="stat-label">Pending Requests</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon pink"><i class="fa-solid fa-bookmark"></i></div>
                <div class="stat-body">
                    <div class="stat-num"><%= totalUsefulMarks %></div>
                    <div class="stat-label">Total Useful Marks</div>
                </div>
            </div>
        </div>

        <!-- Papers table -->
        <div class="section-card">
            <div class="section-header">
                <div class="section-header-left">
                    <span class="section-title">Uploaded Papers</span>
                </div>
                <a href="${pageContext.request.contextPath}/uploadPaper" class="btn-upload">
                    <i class="ti ti-plus"></i> Upload Paper
                </a>
            </div>

            <% if (papers != null && !papers.isEmpty()) { %>
            <div class="data-table-container">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Subject Name</th>
                        <th>Code</th>
                        <th>Year</th>
                        <th>Chapter</th>
                        <th>Exam Type</th>
                        <th>Uploaded By</th>
                        <th>Uploaded On</th>
                        <th>Difficulty</th>
                        <th>Actions</th>
                    </tr>
                </thead>
                <tbody>
                <% for (Paper paper : papers) {
                    pageContext.setAttribute("paper", paper);
                    String diffLabel = paper.getDifficultyLabel();
                    if (diffLabel == null || diffLabel.isEmpty()) diffLabel = "Not Rated";
                    String diffCls = "diff-none";
                    if ("Easy".equalsIgnoreCase(diffLabel))   diffCls = "diff-easy";
                    else if ("Medium".equalsIgnoreCase(diffLabel)) diffCls = "diff-medium";
                    else if ("Hard".equalsIgnoreCase(diffLabel))   diffCls = "diff-hard";
                %>
                    <tr>
                        <td class="td-subject" data-label="Subject">
                            <%= paper.getSubjectName() %>
                            <% if (paper.getDescription() != null && !paper.getDescription().isEmpty()) { %>
                                <div style="font-size:11px;color:var(--text-muted);margin-top:3px;font-style:italic"><%= paper.getDescription() %></div>
                            <% } %>
                        </td>
                        <td data-label="Code"><span class="code-pill"><%= paper.getSubjectCode() %></span></td>
                        <td data-label="Year"><span class="year-pill"><%= paper.getYear() %></span></td>
                        <td data-label="Chapter"><%= paper.getChapter() != null ? paper.getChapter() : "-" %></td>
                        <td data-label="Exam Type">
                            <% if (paper.getExamType() != null && !paper.getExamType().isEmpty()) { %>
                                <span class="count-pill indigo" style="display:inline-block;white-space:nowrap"><%= paper.getExamType() %></span>
                            <% } else { %>
                                <span style="color:var(--text-muted);font-size:12px">—</span>
                            <% } %>
                        </td>
                        <td data-label="Uploaded By"><%= paper.getUploaderUsername() != null ? paper.getUploaderUsername() : "Unknown" %></td>
                        <td data-label="Uploaded On" style="color:var(--text-muted);font-size:12px;white-space:nowrap">
                            <% if (paper.getCreatedAt() != null) { %>
                                <%= paper.getCreatedAt().format(java.time.format.DateTimeFormatter.ofPattern("MMM dd, yyyy")) %>
                            <% } else { %>
                                <span style="color:var(--text-muted);font-style:italic">—</span>
                            <% } %>
                        </td>
                        <td data-label="Difficulty"><span class="diff-badge <%= diffCls %>"><%= diffLabel %></span></td>
                        <td data-label="Actions">
                            <div class="action-btns">
                                <a href="${pageContext.request.contextPath}/viewFile?paperId=<%= paper.getPaperId() %>"
                                   target="_blank" class="act-btn act-view">
                                    <i class="ti ti-eye"></i> View
                                </a>
                                <a href="${pageContext.request.contextPath}/downloadPaper?paperId=<%= paper.getPaperId() %>"
                                   class="act-btn act-download">
                                    <i class="ti ti-download"></i> Download
                                </a>
                                <a href="${pageContext.request.contextPath}/editPaper?paperId=<%= paper.getPaperId() %>"
                                   class="act-btn act-edit">
                                    <i class="ti ti-edit"></i> Edit
                                </a>
                                <form action="${pageContext.request.contextPath}/deletePaper" method="post"
                                      style="display:inline;"
                                      onsubmit="return confirm('Delete this paper? This cannot be undone.');">
                                    <input type="hidden" name="paperId" value="<%= paper.getPaperId() %>">
                                    <button type="submit" class="act-btn act-delete">
                                        <i class="ti ti-trash"></i> Delete
                                    </button>
                                </form>
                            </div>
                        </td>
                    </tr>
                    <tr>
                        <td colspan="9" style="padding:0;border-bottom:1px solid var(--border-color)">
                            <div style="padding:0 16px 12px">
                                <%
                                    List<PaperComment> commentList = commentsMap != null ? commentsMap.get(paper.getPaperId()) : null;
                                    int commentCount = commentList != null ? commentList.size() : 0;
                                %>
                                <%-- Toggle button --%>
                                <button type="button" onclick="toggleComments('comments-<%= paper.getPaperId() %>')"
                                        style="background:none;border:none;color:var(--text-muted);font-size:12px;font-weight:500;cursor:pointer;padding:6px 0;display:flex;align-items:center;gap:6px;font-family:inherit">
                                    <i class="ti ti-message-circle" style="font-size:15px;color:var(--text-muted)"></i>
                                    Comments
                                    <span style="background:var(--btn-bg);color:var(--text-primary);border-radius:50%;min-width:20px;height:20px;padding:0 6px;font-size:10px;font-weight:600;display:inline-flex;align-items:center;justify-content:center;line-height:1"><%= commentCount %></span>
                                </button>
                                <div id="comments-<%= paper.getPaperId() %>" style="display:none;margin-top:8px;background:var(--bg-card);border:1px solid var(--border-color);border-radius:8px;padding:12px 14px">
                                    <%-- Existing comments --%>
                                    <% if (commentList != null && !commentList.isEmpty()) {
                                        for (PaperComment comment : commentList) {
                                            String initial = comment.getUsername() != null && comment.getUsername().length() >= 2 
                                                ? comment.getUsername().substring(0, 2).toUpperCase() 
                                                : "U";
                                    %>
                                            <div style="display:flex;align-items:flex-start;gap:10px;padding:8px 0">
                                                <div style="width:28px;height:28px;border-radius:50%;background:var(--notif-icon-bg);color:var(--notif-icon-color);display:flex;align-items:center;justify-content:center;font-size:10px;font-weight:700;flex-shrink:0">
                                                    <%= initial %>
                                                </div>
                                                <div style="flex:1;min-width:0">
                                                    <div style="font-size:12.5px;font-weight:700;color:var(--text-primary);line-height:1.3">
                                                        <%= comment.getUsername() %>
                                                        <span style="font-size:10.5px;color:var(--text-muted);font-weight:400;margin-left:6px">
                                                            <%= comment.getCreatedAt() %>
                                                        </span>
                                                    </div>
                                                    <div style="font-size:13px;color:var(--text-secondary);margin-top:4px;line-height:1.45;font-weight:400">
                                                        <%= comment.getCommentText() %>
                                                    </div>
                                                </div>
                                                <%
                                                    boolean canDelC = loggedInUser != null && (
                                                        loggedInUser.getUserId() == comment.getUserId() ||
                                                        ("admin".equalsIgnoreCase(loggedInUser.getRole()) && "student".equalsIgnoreCase(comment.getUserRole()))
                                                    );
                                                %>
                                                <% if (canDelC) { %>
                                                    <form action="<%= request.getContextPath() %>/deleteComment" method="post" style="display:inline;margin:0">
                                                        <input type="hidden" name="commentId" value="<%= comment.getCommentId() %>">
                                                        <input type="hidden" name="redirectUrl" value="<%= request.getContextPath() %>/adminDashboard">
                                                        <button type="submit" style="background:none;border:none;color:var(--danger);cursor:pointer;font-size:11px;padding:0">
                                                            <i class="ti ti-trash"></i>
                                                        </button>
                                                    </form>
                                                <% } %>
                                            </div>
                                            <% if (comment.getReplies() != null && !comment.getReplies().isEmpty()) {
                                                for (PaperComment reply : comment.getReplies()) {
                                                    String replyInitial = reply.getUsername() != null && reply.getUsername().length() >= 2
                                                        ? reply.getUsername().substring(0, 2).toUpperCase()
                                                        : "U";
                                                    boolean canDelReply = loggedInUser != null && (
                                                        loggedInUser.getUserId() == reply.getUserId() ||
                                                        ("admin".equalsIgnoreCase(loggedInUser.getRole()) && "student".equalsIgnoreCase(reply.getUserRole()))
                                                    );
                                            %>
                                                <div style="display:flex;align-items:flex-start;gap:8px;padding:8px 0;margin-left:38px">
                                                    <div style="width:24px;height:24px;border-radius:50%;background:var(--badge-purple-bg);color:var(--badge-purple-text);display:flex;align-items:center;justify-content:center;font-size:9px;font-weight:700;flex-shrink:0">
                                                        <%= replyInitial %>
                                                    </div>
                                                    <div style="flex:1;min-width:0">
                                                        <div style="font-size:12px;font-weight:700;color:var(--text-primary);line-height:1.3">
                                                            <%= reply.getUsername() %>
                                                            <span style="font-size:10px;color:var(--text-muted);font-weight:400;margin-left:6px"><%= reply.getCreatedAt() %></span>
                                                        </div>
                                                        <div style="font-size:13px;color:var(--text-secondary);margin-top:3px;line-height:1.45"><%= reply.getCommentText() %></div>
                                                    </div>
                                                    <% if (canDelReply) { %>
                                                    <form action="<%= request.getContextPath() %>/deleteComment" method="post" style="display:inline;margin:0">
                                                        <input type="hidden" name="commentId" value="<%= reply.getCommentId() %>">
                                                        <input type="hidden" name="redirectUrl" value="<%= request.getContextPath() %>/adminDashboard">
                                                        <button type="submit"
                                                                onclick="return confirm('Delete this reply?')"
                                                                style="background:none;border:none;color:var(--danger);cursor:pointer;font-size:11px;display:flex;align-items:center;padding:0">
                                                            <i class="ti ti-trash"></i>
                                                        </button>
                                                    </form>
                                                    <% } %>
                                                </div>
                                            <%  }
                                            } %>
                                            <% if (loggedInUser != null && comment.getUserId() != loggedInUser.getUserId()) { %>
                                                <button type="button" onclick="toggleReplyForm('admin-reply-<%= paper.getPaperId() %>-<%= comment.getCommentId() %>')"
                                                        style="background:none;border:none;color:var(--text-muted);font-size:11px;cursor:pointer;margin-left:38px;margin-top:2px;display:inline-flex;align-items:center;gap:4px;padding:2px 0;font-family:inherit">
                                                    <i class="ti ti-arrow-back-up" style="font-size:12px"></i> Reply
                                                </button>
                                                <div id="admin-reply-<%= paper.getPaperId() %>-<%= comment.getCommentId() %>" style="display:none;margin-left:28px;margin-top:6px">
                                                    <form action="<%= request.getContextPath() %>/addComment" method="post" style="display:flex;gap:6px;align-items:center">
                                                        <input type="hidden" name="paperId" value="<%= paper.getPaperId() %>">
                                                        <input type="hidden" name="parentCommentId" value="<%= comment.getCommentId() %>">
                                                        <input type="hidden" name="redirectUrl" value="<%= request.getContextPath() %>/adminDashboard">
                                                        <input type="text" name="commentText" placeholder="Write a reply..." maxlength="200" required
                                                               style="flex:1;padding:6px 10px;border:1.5px solid var(--border-color);border-radius:7px;font-size:12px;font-family:inherit;outline:none;background:var(--input-bg);color:var(--text-primary)">
                                                        <button type="submit"
                                                                style="background:var(--bg-sidebar);color:#fff;border:none;border-radius:7px;padding:6px 12px;font-size:11.5px;font-weight:600;cursor:pointer;font-family:inherit;white-space:nowrap">
                                                            Post Reply
                                                        </button>
                                                    </form>
                                                </div>
                                            <% } %>
                                    <%  }
                                    } else { %>
                                        <div style="font-size:12px;color:var(--text-muted);font-style:italic;padding:4px 0">
                                            No comments yet. Be the first to comment!
                                        </div>
                                    <% } %>

                                    <%-- Add comment form --%>
                                    <form action="<%= request.getContextPath() %>/addComment" method="post" style="display:flex;gap:8px;margin-top:10px;align-items:center">
                                        <input type="hidden" name="paperId" value="<%= paper.getPaperId() %>">
                                        <input type="hidden" name="redirectUrl" value="<%= request.getContextPath() %>/adminDashboard">
                                        <input type="text" name="commentText" placeholder="Add a comment..." maxlength="300" required style="flex:1;padding:8px 12px;border:1.5px solid var(--border-color);border-radius:10px;font-size:13px;font-family:inherit;outline:none;background:var(--input-bg);color:var(--text-primary)">
                                        <button type="submit" style="background:var(--bg-sidebar);color:#fff;border:none;border-radius:10px;padding:8px 16px;font-size:12.5px;font-weight:600;cursor:pointer;font-family:inherit">
                                            Post
                                        </button>
                                    </form>
                                </div>
                            </div>
                        </td>
                    </tr>
                <% } %>
                </tbody>
            </table>
            </div>
            <% } else { %>
            <div class="empty-state">
                <i class="fa-regular fa-folder-open" style="color:var(--text-muted);"></i>
                <p>No papers uploaded yet.</p>
            </div>
            <% } %>
        </div>

        <!-- Bottom row: Recent Requests full width -->
        <div class="bottom-grid" style="grid-template-columns: 1fr;">

            <!-- Recent Requests -->
            <div class="section-card" style="margin-bottom:0;">
                <div class="section-header">
                    <div class="section-header-left">
                        <span class="section-title">Recent Requests</span>
                        <span class="count-pill amber"><%= pendingCount %> pending</span>
                    </div>
                </div>
                <% if (requests != null && !requests.isEmpty()) {
                    int shown = 0;
                    for (PaperRequest req : requests) {
                        if (shown >= 5) break;
                        String st = req.getStatus() != null ? req.getStatus().toLowerCase() : "pending";
                        if ("approved".equals(st) || "accepted".equals(st)) {
                            st = "completed";
                        }
                        String stCls = "s-pending";
                        if ("rejected".equals(st))  stCls = "s-rejected";
                        else if ("completed".equals(st)) stCls = "s-completed";
                        String reqTime = req.getCreatedAt() != null ? req.getCreatedAt().format(dtf) : "-";
                        shown++;
                %>
                    <div class="req-row">
                        <div class="req-left">
                            <div class="req-subject"><%= req.getSubjectName() %> (<%= req.getSubjectCode() %>)</div>
                            <div class="req-meta"><%= req.getRequesterUsername() != null ? req.getRequesterUsername() : "Unknown" %> &middot; <%= reqTime %></div>
                        </div>
                        <span class="status-pill <%= stCls %>"><%= st %></span>
                    </div>
                <% } } else { %>
                    <div class="empty-state" style="padding:28px 20px;">
                        <i class="ti ti-folder-off" style="color:var(--text-muted); font-size:28px;"></i>
                        <p>No requests yet.</p>
                    </div>
                <% } %>
            </div>

        </div><!-- /.bottom-grid -->
    </div><!-- /.content -->
</div><!-- /.main -->

<script>
    function toggleComments(id) {
        const el = document.getElementById(id);
        if (el) {
            el.style.display = (el.style.display === 'none') ? 'block' : 'none';
        }
    }

    function replyToComment(paperId, username) {
        const input = document.querySelector(`#comments-${paperId} input[name="commentText"]`);
        if (input) {
            input.value = `@${username} `;
            input.focus();
        }
    }

    function toggleReplyForm(id) {
        const el = document.getElementById(id);
        if (el) {
            el.style.display = el.style.display === 'none' ? 'flex' : 'none';
        }
    }

</script>

<div id="pwToast"><i class="ti ti-circle-check"></i><span id="pwToastMsg"></span></div>

<script>
function toggleSidebar() {
    const sb = document.querySelector('.sidebar');
    const body = document.body;
    if (sb) {
        sb.classList.toggle('open');
        body.classList.toggle('sidebar-open');
    }
}

// Close sidebar when clicking backdrop
document.addEventListener('click', function(e) {
    const sidebar = document.querySelector('.sidebar');
    const menuToggle = document.querySelector('.menu-toggle');
    const body = document.body;
    
    if (body.classList.contains('sidebar-open') && 
        !sidebar.contains(e.target) && 
        !menuToggle.contains(e.target)) {
        sidebar.classList.remove('open');
        body.classList.remove('sidebar-open');
    }
});
</script>

<script>
(function() {
    var days=['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
    // Theme and date initialization in topbar-actions.jspf
})();
</script>

<div class="pw-toast-container" id="pwToastContainer"></div>
<script>
function showToast(message, type, duration) {
  type = type || 'success';
  duration = duration || 4000;

  const container = document.getElementById('pwToastContainer');
  const toast = document.createElement('div');
  toast.className = 'pw-toast ' + type;

  const icons = {
    success: 'ti-circle-check',
    error:   'ti-circle-x',
    info:    'ti-info-circle',
    warning: 'ti-alert-triangle'
  };

  const icon = document.createElement('i');
  icon.className = 'ti ' + icons[type] + ' pw-toast-icon';
  
  const msgSpan = document.createElement('span');
  msgSpan.className = 'pw-toast-msg';
  msgSpan.textContent = message;
  
  const closeBtn = document.createElement('button');
  closeBtn.type = 'button';
  closeBtn.className = 'pw-toast-close';
  closeBtn.onclick = function() { this.closest('.pw-toast').remove(); };
  closeBtn.innerHTML = '<i class="ti ti-x"></i>';
  
  toast.appendChild(icon);
  toast.appendChild(msgSpan);
  toast.appendChild(closeBtn);

  container.appendChild(toast);

  requestAnimationFrame(() => {
    requestAnimationFrame(() => toast.classList.add('show'));
  });

  setTimeout(() => {
    toast.classList.remove('show');
    setTimeout(() => toast.remove(), 350);
  }, duration);
}

window.addEventListener('load', function() {
  const p = new URLSearchParams(window.location.search);

  const messages = {
    'uploaded':        ['Paper uploaded successfully!',    'success'],
    'updated':         ['Paper updated successfully!',     'success'],
    'deleted':         ['Paper deleted successfully!',     'success'],
    'marked':          ['Marked as useful!',               'success'],
    'unmarked':        ['Removed from useful marks.',      'info'],
    'voted':           ['Difficulty vote saved!',          'success'],
    'rated':           ['Difficulty vote saved!',          'success'],
    'commented':       ['Comment posted!',                 'success'],
    'comment_deleted': ['Comment deleted.',                'info'],
    'submitted':       ['Request submitted successfully!', 'success'],
    'request_deleted': ['Request deleted.',                'info'],
    'status_updated':  ['Status updated successfully!',    'success'],
    'logged_out':      ['You have been logged out.',       'info'],
    'registered':      ['Account created! Please log in.', 'success'],
    'error':           ['Something went wrong. Try again.', 'error'],
    'unauthorized':    ['Please log in to continue.',      'warning'],
    'invalid':         ['Invalid input. Please check your fields.', 'warning'],
  };

  for (const [param, [msg, type]] of Object.entries(messages)) {
    if (p.get(param) === 'true' || p.get(param) === '1') {
      showToast(msg, type);
      break;
    }
  }

  const customMsg = p.get('msg');
  const customType = p.get('msgType') || 'info';
  if (customMsg) {
    showToast(customMsg, customType);
  }
});
</script>

<script>
(function() {
  var savedScroll = sessionStorage.getItem('scrollPos_' + window.location.pathname);
  var qs = window.location.search;
  if (savedScroll && (
    qs.indexOf('voted=true') !== -1 || qs.indexOf('rated=true') !== -1 ||
    qs.indexOf('marked=true') !== -1 || qs.indexOf('unmarked=true') !== -1 ||
    qs.indexOf('commented=true') !== -1 || qs.indexOf('comment_deleted=true') !== -1 ||
    qs.indexOf('request_deleted=true') !== -1 || qs.indexOf('submitted=true') !== -1 ||
    qs.indexOf('status_updated=true') !== -1 || qs.indexOf('deleted=true') !== -1 ||
    qs.indexOf('updated=true') !== -1 || qs.indexOf('msg_sent=true') !== -1 ||
    qs.indexOf('msg_deleted=true') !== -1
  )) {
    window.scrollTo(0, parseInt(savedScroll, 10));
  }
  document.addEventListener('submit', function() {
    sessionStorage.setItem('scrollPos_' + window.location.pathname, window.scrollY.toString());
  });
  window.addEventListener('beforeunload', function() {
    sessionStorage.setItem('scrollPos_' + window.location.pathname, window.scrollY.toString());
  });
})();
</script>

<script>
// Notification dropdown toggle
function toggleNotifDropdown(e) {
    e.stopPropagation();
    document.getElementById('notifDropdown').classList.toggle('open');
}
document.addEventListener('click', function(e) {
    var wrap = document.getElementById('notifWrap');
    if (wrap && !wrap.contains(e.target)) {
        var dd = document.getElementById('notifDropdown');
        if (dd) dd.classList.remove('open');
    }
});
</script>

</body>
</html>
