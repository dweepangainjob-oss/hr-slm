CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS leave_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id UUID NOT NULL REFERENCES employees(id),
  leave_type TEXT NOT NULL,
  starts_on DATE NOT NULL,
  ends_on DATE NOT NULL,
  days NUMERIC(6,2) NOT NULL CHECK (days > 0),
  status TEXT NOT NULL CHECK (status IN ('pending','approved','rejected','cancelled')) DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (ends_on >= starts_on)
);
CREATE TABLE IF NOT EXISTS attendance_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id UUID NOT NULL REFERENCES employees(id),
  work_date DATE NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('present','absent','remote','holiday','leave')),
  check_in TIMESTAMPTZ,
  check_out TIMESTAMPTZ,
  UNIQUE (employee_id, work_date)
);
CREATE TABLE IF NOT EXISTS roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE
);
CREATE TABLE IF NOT EXISTS employee_roles (
  employee_id UUID NOT NULL REFERENCES employees(id),
  role_id UUID NOT NULL REFERENCES roles(id),
  PRIMARY KEY (employee_id, role_id)
);
CREATE INDEX IF NOT EXISTS leave_requests_employee_status_idx ON leave_requests(employee_id, status);
CREATE INDEX IF NOT EXISTS attendance_employee_date_idx ON attendance_records(employee_id, work_date DESC);
