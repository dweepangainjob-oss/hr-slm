"""PostgreSQL repository for authoritative employee and leave state.

The repository never stores model memory as HR truth. Install psycopg[binary] in
service deployments; imports fail clearly if the database adapter is missing.
"""
from __future__ import annotations

from dataclasses import dataclass
from typing import Any


@dataclass(frozen=True)
class EmployeeRecord:
    id: str
    full_name: str
    department: str | None
    role_title: str
    employment_status: str
    leave_balance_days: float


class EmployeeRepository:
    def __init__(self, connection: Any) -> None:
        self.connection = connection

    def get(self, employee_id: str) -> EmployeeRecord | None:
        with self.connection.cursor() as cursor:
            cursor.execute("""
                SELECT e.id, e.full_name, d.name, e.role_title,
                       e.employment_status, e.leave_balance_days
                FROM employees e
                LEFT JOIN departments d ON d.id = e.department_id
                WHERE e.id = %s
            """, (employee_id,))
            row = cursor.fetchone()
        return EmployeeRecord(*row) if row else None

    def update_leave_balance(self, employee_id: str, days: float) -> EmployeeRecord | None:
        if days < 0:
            raise ValueError("leave balance cannot be negative")
        with self.connection.cursor() as cursor:
            cursor.execute("UPDATE employees SET leave_balance_days = %s, updated_at = now() WHERE id = %s", (days, employee_id))
        self.connection.commit()
        return self.get(employee_id)

    def create_audit_event(self, request_id: str, action: str, resource_type: str, result: str, user_id: str | None = None, metadata: dict[str, Any] | None = None) -> None:
        import json
        with self.connection.cursor() as cursor:
            cursor.execute("""
                INSERT INTO audit_events (id, request_id, user_id, action, resource_type, result, metadata)
                VALUES (gen_random_uuid(), %s, %s, %s, %s, %s, %s::jsonb)
            """, (request_id, user_id, action, resource_type, result, json.dumps(metadata or {})))
        self.connection.commit()
