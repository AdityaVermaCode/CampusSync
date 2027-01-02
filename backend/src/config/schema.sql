-- Enums for strict data integrity (Source Attribution)
CREATE TYPE user_role AS ENUM ('STUDENT', 'FACULTY', 'ADMIN');
CREATE TYPE source_platform AS ENUM ('CAMPUS_SYNC_NATIVE', 'KONFHUB', 'MEETUP', 'MLH', 'OTHER');
CREATE TYPE sync_method AS ENUM ('NATIVE_BOOKING', 'API_OAUTH', 'WEBHOOK', 'MANUAL_UPLOAD', 'EMAIL_PARSE');
CREATE TYPE sync_status AS ENUM ('VERIFIED', 'PENDING', 'FAILED');

-- 1. Users (Unified campus identity)
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  enrollment_no TEXT UNIQUE,
  role user_role NOT NULL DEFAULT 'STUDENT',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Linked External Accounts (Stores OAuth/API tokens per platform)
CREATE TABLE linked_accounts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  platform source_platform NOT NULL,
  external_user_id TEXT,
  access_token TEXT, -- encrypt before storing in production
  connected_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (user_id, platform)
);

-- 3. Events (Both internal university events & linked external ones)
CREATE TABLE events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT,
  venue TEXT,
  event_date TIMESTAMPTZ NOT NULL,
  capacity INT CHECK (capacity IS NULL OR capacity >= 0),
  source_platform source_platform NOT NULL DEFAULT 'CAMPUS_SYNC_NATIVE',
  external_event_id TEXT,
  registration_url TEXT,
  created_by UUID REFERENCES users(id),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Tickets (Unified wallet + source attribution + QR token)
CREATE TABLE tickets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  event_id UUID NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  source_platform source_platform NOT NULL DEFAULT 'CAMPUS_SYNC_NATIVE',
  external_ticket_id TEXT,
  sync_method sync_method NOT NULL DEFAULT 'NATIVE_BOOKING',
  sync_status sync_status NOT NULL DEFAULT 'VERIFIED',
  qr_code_hash TEXT UNIQUE NOT NULL,
  raw_payload JSONB, -- stores original KonfHub/Meetup webhook JSON for debugging
  booked_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (user_id, event_id) -- prevents duplicate bookings at the DB level
);

-- 5. Attendance Logs (Idempotent QR check-in)
CREATE TABLE attendance_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id UUID UNIQUE NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
  scanned_by UUID REFERENCES users(id),
  scanned_at TIMESTAMPTZ DEFAULT NOW()
);