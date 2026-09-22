import Link from "next/link";
import { Activity, ArrowUpRight, CalendarDays, CheckCircle2, CircleAlert, Clock3, FileCheck2, Sparkles, UsersRound } from "lucide-react";

const bars = [42, 50, 44, 62, 58, 71, 68, 83, 77, 91, 88, 96];
const insights = [
  ["12", "attendance patterns need a closer look", "Mostly concentrated in the Operations team"],
  ["07", "leave requests are waiting for approval", "Two requests cross the policy threshold"],
  ["04", "roles have low candidate availability", "Engineering and Data are most affected"],
];
const activity = [
  ["JD", "Jordan Davis", "submitted a leave request", "2m ago", "Pending", "amber"],
  ["RK", "Rina Kapoor", "completed policy acknowledgement", "24m ago", "Completed", "green"],
  ["ML", "Marcus Lee", "moved to technical interview", "1h ago", "Recruitment", "blue"],
  ["SY", "Sofia Young", "uploaded a contract document", "2h ago", "Completed", "green"],
];

export default function Dashboard() {
  return <div className="content">
    <div className="page-heading"><div><div className="eyebrow">Tuesday, September 22, 2026</div><h1>Good morning, Alex.</h1><p className="subhead">Here is the people operations pulse across your organization.</p></div><Link href="/assistant" className="button primary"><Sparkles size={15} /> Ask HR-SLM</Link></div>
    <section className="kpi-grid">
      <div className="card kpi" style={{ gridColumn: "1 / -1" }}>
        <div className="kpi-icon"><Sparkles size={16} /></div>
        <div className="kpi-label">SLM status</div>
        <div className="kpi-value" style={{ fontSize: 21 }}>Offline checkpoint + online fallback</div>
        <div className="kpi-change">Custom HR-SLM checkpoint loads successfully; Ollama can be used when available.</div>
      </div>
      <Metric icon={<UsersRound size={16} />} label="Total employees" value="1,284" change="↑ 8.2% this year" />
      <Metric icon={<CalendarDays size={16} />} label="Leave requests" value="24" change="↑ 6 need attention" />
      <Metric icon={<BriefcaseIcon />} label="Open positions" value="38" change="↑ 12 in pipeline" />
      <Metric icon={<Activity size={16} />} label="Attendance today" value="94.8%" change="↑ 1.4% vs last week" />
    </section>
    <div className="grid-main"><section className="card panel"><div className="panel-heading"><div><h2>People growth</h2><p>Headcount across the last 12 months</p></div><div className="legend"><span className="active">This year</span><span>Last year</span></div></div><div className="chart">{bars.map((height, index) => <div className="bar-wrap" key={index}><div className={`bar${index > 8 ? " current" : ""}`} style={{ height: `${height}%` }} /></div>)}</div><div style={{ display: "flex", justifyContent: "space-between", color: "#9aa7a8", fontSize: 10, paddingTop: 8 }}><span>Oct 25</span><span>Jan</span><span>Apr</span><span>Jul</span><span>Sep 26</span></div></section>
      <section className="card panel"><div className="panel-heading"><div><h2>AI insights</h2><p>Signals from your HR intelligence layer</p></div><Sparkles size={17} color="#e97f45" /></div>{insights.map(([number, title, description]) => <div className="insight" key={title}><div className="insight-mark"><CircleAlert size={14} /></div><div><strong><em style={{ color: "#d17b38", fontStyle: "normal" }}>{number}</em> {title}</strong><p>{description}</p></div><ArrowUpRight size={14} color="#a3afb0" /></div>)}</section></div>
    <div className="grid-secondary"><section className="card panel"><div className="panel-heading"><div><h2>Recent activity</h2><p>Live updates from your workspace</p></div><a className="link" href="/audit">View audit log</a></div>{activity.map(([initials, name, action, time, status, tone]) => <div className="activity" key={name}><span className="avatar">{initials}</span><div className="activity-text"><strong>{name}</strong> {action}<span>{time}</span></div><span className={`status ${tone}`}>{status}</span></div>)}</section><section className="card panel"><div className="panel-heading"><div><h2>Today at a glance</h2><p>Operational readiness across teams</p></div><a className="link" href="/analytics">Open analytics</a></div><div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 12 }}><Mini label="Present today" value="1,218" icon={<CheckCircle2 size={15} />} tone="green" /><Mini label="Pending approvals" value="18" icon={<Clock3 size={15} />} tone="amber" /><Mini label="Documents expiring" value="18" icon={<FileCheck2 size={15} />} tone="blue" /><Mini label="Open HR requests" value="42" icon={<Activity size={15} />} tone="green" /></div></section></div>
  </div>;
}
function Metric({ icon, label, value, change }: { icon: React.ReactNode; label: string; value: string; change: string }) { return <div className="card kpi"><div className="kpi-icon">{icon}</div><div className="kpi-label">{label}</div><div className="kpi-value">{value}</div><div className="kpi-change">{change}</div></div>; }
function Mini({ icon, label, value, tone }: { icon: React.ReactNode; label: string; value: string; tone: string }) { return <div style={{ padding: "14px 12px", border: "1px solid #edf0ee", borderRadius: 9 }}><div style={{ color: tone === "amber" ? "#d28c28" : tone === "blue" ? "#4c8bb1" : "#4caa81", display: "flex", gap: 6, alignItems: "center", fontSize: 11 }}>{icon}{label}</div><strong style={{ display: "block", fontFamily: "Space Grotesk", fontSize: 23, marginTop: 9 }}>{value}</strong></div>; }
function BriefcaseIcon() { return <span style={{ fontSize: 15 }}>▣</span>; }
