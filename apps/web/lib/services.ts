export type Citation = { title: string; version: string; section: string };
export type AssistantResponse = { answer: string; intent: string; source: string; citations: Citation[] };

export interface AIService {
  ask(message: string): Promise<AssistantResponse>;
}

export interface EmployeeService {
  list(): Promise<unknown[]>;
}

export interface PolicyService {
  list(): Promise<unknown[]>;
}

const apiUrl = (process.env.NEXT_PUBLIC_API_URL || "http://localhost:8080").replace(/\/$/, "");

function unwrapPayload<T>(payload: unknown): T {
  if (payload && typeof payload === "object" && "data" in payload) {
    return (payload as { data: T }).data;
  }
  return payload as T;
}

export const mockAwareAIService: AIService = {
  async ask(message) {
    const response = await fetch(`${apiUrl}/api/v1/assistant/ask`, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ message }) });
    const payload = await response.json();
    if (!response.ok) throw new Error(payload.error?.message || payload.message || "Assistant request failed");
    return unwrapPayload<AssistantResponse>(payload);
  }
};

export const employeeService: EmployeeService = {
  async list() {
    const response = await fetch(`${apiUrl}/api/v1/employees`);
    const payload = await response.json();
    return unwrapPayload<unknown[]>(payload) || [];
  }
};

export const policyService: PolicyService = {
  async list() {
    const response = await fetch(`${apiUrl}/api/v1/policies`);
    const payload = await response.json();
    return unwrapPayload<unknown[]>(payload) || [];
  }
};
