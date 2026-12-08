-- Safe to run more than once.

CREATE TABLE IF NOT EXISTS organizations (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name          text NOT NULL,
  email         text NOT NULL,
  phone         text NOT NULL,
  password_hash text NOT NULL,
  logo_url      text,
  description   text NOT NULL DEFAULT '',
  is_active     boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS organizations_email_key ON organizations (lower(email));

CREATE TABLE IF NOT EXISTS events (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id         uuid NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  slug                    text NOT NULL UNIQUE,
  name                    text NOT NULL,
  description             text NOT NULL DEFAULT '',
  category                text NOT NULL,
  event_date              date NOT NULL,
  start_time              time NOT NULL,
  end_time                time NOT NULL,
  mode                    text NOT NULL CHECK (mode IN ('online', 'offline')),
  venue                   text NOT NULL,
  organizer_details       text NOT NULL DEFAULT '',
  contact_info            text NOT NULL DEFAULT '',
  banner_url              text,
  logo_url                text,
  status                  text NOT NULL DEFAULT 'draft'
                          CHECK (status IN ('draft', 'published', 'cancelled')),
  registrations_closed    boolean NOT NULL DEFAULT false,
  registration_opens_at   timestamptz,
  registration_closes_at  timestamptz,
  max_registrations       integer CHECK (max_registrations > 0),
  -- Landing page: theme (colors, font) and an ordered array of sections.
  page_config             jsonb NOT NULL DEFAULT '{"theme": {}, "sections": []}',
  created_at              timestamptz NOT NULL DEFAULT now(),
  updated_at              timestamptz NOT NULL DEFAULT now(),
  CHECK (end_time > start_time),
  CHECK (registration_closes_at > registration_opens_at)
);
CREATE INDEX IF NOT EXISTS events_org_date_idx ON events (organization_id, event_date);

CREATE TABLE IF NOT EXISTS form_fields (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id    uuid NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  label       text NOT NULL,
  field_type  text NOT NULL CHECK (field_type IN
              ('short_text','long_text','email','phone','number','dropdown','radio','checkbox','date')),
  is_required boolean NOT NULL DEFAULT false,
  options     jsonb NOT NULL DEFAULT '[]',
  position    integer NOT NULL,
  -- Removed fields are hidden, not deleted, so old answers keep their label.
  is_archived boolean NOT NULL DEFAULT false
);
CREATE INDEX IF NOT EXISTS form_fields_event_idx ON form_fields (event_id, position);

CREATE TABLE IF NOT EXISTS ticket_categories (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id  uuid NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  name      text NOT NULL,
  quantity  integer NOT NULL CHECK (quantity > 0),
  position  integer NOT NULL DEFAULT 0,
  UNIQUE (event_id, name),
  -- Target for the composite foreign key on registrations.
  UNIQUE (id, event_id)
);

CREATE TABLE IF NOT EXISTS registrations (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id           uuid NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  ticket_category_id uuid NOT NULL,
  -- Human-readable ID shown to the participant.
  code               text NOT NULL UNIQUE,
  -- Every event collects these three, so search can use real columns.
  full_name          text NOT NULL,
  email              text NOT NULL,
  phone              text NOT NULL DEFAULT '',
  created_at         timestamptz NOT NULL DEFAULT now(),
  -- The category must belong to the same event as the registration.
  FOREIGN KEY (ticket_category_id, event_id) REFERENCES ticket_categories (id, event_id)
);
CREATE INDEX IF NOT EXISTS registrations_event_idx ON registrations (event_id, created_at DESC);
CREATE INDEX IF NOT EXISTS registrations_category_idx ON registrations (ticket_category_id);

-- Answers to the organizer's custom fields, one row per field.
CREATE TABLE IF NOT EXISTS registration_answers (
  registration_id uuid NOT NULL REFERENCES registrations(id) ON DELETE CASCADE,
  field_id        uuid NOT NULL REFERENCES form_fields(id) ON DELETE CASCADE,
  value           jsonb NOT NULL,
  PRIMARY KEY (registration_id, field_id)
);