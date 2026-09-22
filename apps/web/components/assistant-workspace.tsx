"use client";

import { useState } from "react";
import { ArrowUp, BookOpen, Check, FileText, Mic, Paperclip, Plus, Search, ShieldCheck, Sparkles, UserRound } from "lucide-react";
import { mockAwareAIService } from "../lib/services";

const prompts = ["How many annual leave days do I have?", "Which policies need acknowledgement?", "Show me hiring progress this quarter"];

export function AssistantWorkspace() {
  const [message, setMessage] = useState("");
  const [sent, setSent] = useState(false);
  const [response, setResponse] = useState("");
  const [loading, setLoading] = useState(false);

  async function askAssistant(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!message.trim()) return;
    setSent(true);
    setLoading(true);
    try {
      const payload = await mockAwareAIService.ask(message);
      setResponse(payload.answer);
    } catch {
      setResponse("The gateway is unavailable. Check that the HR-SLM API gateway is running and try again.");
    } finally {
      setLoading(false);
    }
  }

  return <div className="content assistant-page">
    <div className="page-heading">
      <div><div className="eyebrow">HR-SLM intelligence layer</div><h1>Ask your people workspace.</h1><p className="subhead">Grounded answers, clear evidence, and safe actions for every HR moment.</p></div>
      <button className="button secondary"><ShieldCheck size={15} /> Secure session</button>
    </div>
    <div className="assistant-layout">
      <aside className="card conversation-list">
        <div className="conversation-top"><h3>Conversations</h3><button className="icon-button" aria-label="New conversation"><Plus size={16} /></button></div>
        <label className="search"><Search size={14} /><input placeholder="Find a conversation" /></label>
        {["Leave balance & policy", "Q3 hiring pulse", "Benefits enrollment", "Attendance anomaly review"].map((item, index) => <div className={`conversation ${index === 0 ? "selected" : ""}`} key={item}><Sparkles size={14} /><span>{item}<small>{index === 0 ? "Just now" : `${index + 1}d ago`}</small></span></div>)}
      </aside>
      <section className="card chat-panel">
        <div className="chat-header"><div><span className="live-dot" />HR-SLM <span className="muted">· Policy-grounded</span></div><span className="muted">Model provider · hybrid</span></div>
        <div className="chat-messages">
          <div className="message user"><span className="avatar">AM</span><div>How many annual leave days do I have?</div></div>
          <div className="message assistant"><span className="ai-avatar"><Sparkles size={14} /></span><div><p>You have <strong>14 days</strong> of annual leave available this year. You have used 6 of your 20 allocated days.</p><LeaveCard /><div className="citation"><BookOpen size={14} /><span><strong>Annual Leave Policy v3.2</strong><small>Section 4.2 · retrieved just now</small></span><span className="link">View source</span></div></div></div>
          {sent && <div className="message user"><span className="avatar">AM</span><div>{message}</div></div>}
          {sent && <div className="message assistant"><span className="ai-avatar"><Sparkles size={14} /></span><div>{loading ? "Checking the HR intelligence layer..." : response}</div></div>}
        </div>
        <div className="suggestion-row">{prompts.map((prompt) => <button key={prompt} onClick={() => setMessage(prompt)}>{prompt}</button>)}</div>
        <form className="composer" onSubmit={askAssistant}><button type="button" className="icon-button" aria-label="Attach file"><Paperclip size={17} /></button><input value={message} onChange={(event) => setMessage(event.target.value)} placeholder="Ask about people, policy, or your next action..." /><button type="button" className="icon-button" aria-label="Voice input"><Mic size={17} /></button><button className="send-button" aria-label="Send"><ArrowUp size={16} /></button></form>
      </section>
      <aside className="card context-panel">
        <div className="panel-heading"><div><h3>Active context</h3><p>What HR-SLM can use right now</p></div><button className="link" style={{ border: 0, background: "transparent" }}>Clear</button></div>
        <ContextRow icon={<UserRound size={14} />} label="Employee" value="Alex Morgan" /><ContextRow icon={<FileText size={14} />} label="Department" value="People Operations" />
        <div className="context-divider" /><div className="eyebrow">Relevant sources</div>{["Annual Leave Policy", "Employee handbook", "HRMS leave records"].map((source) => <div className="source" key={source}><Check size={13} color="#2e9b70" /><span>{source}</span></div>)}
        <div className="context-note"><ShieldCheck size={15} /><span>Actions require your confirmation before they change HR records.</span></div>
      </aside>
    </div>
  </div>;
}

function LeaveCard() { return <div className="leave-card"><div className="leave-card-heading"><div><strong>Annual leave</strong><small>Current balance</small></div><span className="status green">Verified</span></div><div className="leave-stat"><strong>14</strong><span>available days</span><div className="progress"><i /></div></div><div className="leave-meta"><span>Used <b>6</b></span><span>Allocated <b>20</b></span><button className="button primary">Apply for leave</button></div></div>; }
function ContextRow({ icon, label, value }: { icon: React.ReactNode; label: string; value: string }) { return <div className="context-row"><span className="context-icon">{icon}</span><span><small>{label}</small><strong>{value}</strong></span></div>; }
