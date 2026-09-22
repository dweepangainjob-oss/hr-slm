"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { Bell, Bot, BriefcaseBusiness, Building2, ChartNoAxesCombined, CircleHelp, ClipboardCheck, FileText, Gauge, LayoutDashboard, LockKeyhole, Search, Settings2, ShieldCheck, Users, Workflow } from "lucide-react";

const nav = [
  { label: "Overview", href: "/", icon: LayoutDashboard },
  { label: "AI Assistant", href: "/assistant", icon: Bot },
  { label: "People", href: "/employees", icon: Users },
  { label: "Attendance", href: "/attendance", icon: ClipboardCheck },
  { label: "Leave & time off", href: "/leave", icon: BriefcaseBusiness },
  { label: "Payroll", href: "/payroll", icon: Building2 },
  { label: "Recruitment", href: "/recruitment", icon: Users },
  { label: "Policies", href: "/policies", icon: FileText },
];
const operate = [
  { label: "Analytics", href: "/analytics", icon: ChartNoAxesCombined },
  { label: "Workflows", href: "/workflows", icon: Workflow },
  { label: "AI control center", href: "/ai/models", icon: Gauge },
  { label: "Security & audit", href: "/security", icon: ShieldCheck },
];

export function AppShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  return <div className="shell">
    <aside className="sidebar">
      <Link href="/" className="brand"><span className="brand-mark">H</span><span><strong>HR-SLM</strong><small>people intelligence</small></span></Link>
      <div className="nav-label">Workspace</div>
      {nav.map((item) => <NavItem key={item.href} {...item} active={pathname === item.href || (item.href !== "/" && pathname.startsWith(item.href))} />)}
      <div className="nav-label">Operate</div>
      {operate.map((item) => <NavItem key={item.href} {...item} active={pathname.startsWith(item.href)} />)}
      <div className="sidebar-spacer" />
      <div className="system-status"><div className="status-row"><span><i className="dot" />All systems</span><strong>Healthy</strong></div><div style={{ color: "#6e908e", fontSize: 10, marginTop: 8 }}>Last checked just now</div></div>
      <div className="user-mini"><span className="avatar">AM</span><span><strong>Alex Morgan</strong><span>People Operations</span></span><Settings2 size={15} style={{ marginLeft: "auto", color: "#77918f" }} /></div>
    </aside>
    <main className="main">
      <header className="topbar"><div className="breadcrumb">Workspace <strong>/ {pathname === "/" ? "Overview" : pathname.split("/").filter(Boolean).map((part) => part.replace("-", " ")).join(" / ")}</strong></div><div className="top-actions"><label className="search"><Search size={15} /><input placeholder="Search anything" aria-label="Search anything" /></label><button className="icon-button" aria-label="Help"><CircleHelp size={18} /></button><button className="icon-button" aria-label="Notifications"><Bell size={18} /><i className="notification-dot" /></button><span className="avatar">AM</span></div></header>
      {children}
    </main>
  </div>;
}

function NavItem({ label, href, icon: Icon, active }: { label: string; href: string; icon: typeof LayoutDashboard; active: boolean }) {
  return <Link href={href} className={`nav-item${active ? " active" : ""}`}><Icon /><span>{label}</span></Link>;
}
