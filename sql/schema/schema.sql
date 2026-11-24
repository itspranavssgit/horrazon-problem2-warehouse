-- PostgreSQL 15+. Core 3NF transactional/reporting model.
-- Safe parsers let staging retain invalid strings without aborting the migration.
CREATE OR REPLACE FUNCTION safe_date(value text) RETURNS date
LANGUAGE plpgsql IMMUTABLE STRICT AS $$ BEGIN RETURN value::date; EXCEPTION WHEN others THEN RETURN NULL; END $$;
CREATE OR REPLACE FUNCTION safe_timestamptz(value text) RETURNS timestamptz
LANGUAGE plpgsql STABLE STRICT AS $$ BEGIN RETURN value::timestamptz; EXCEPTION WHEN others THEN RETURN NULL; END $$;

CREATE TABLE IF NOT EXISTS platform (platform_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE IF NOT EXISTS campaign (campaign_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, platform_id smallint NOT NULL REFERENCES platform, name text NOT NULL, UNIQUE(platform_id,name));
CREATE TABLE IF NOT EXISTS daily_ad_spend (campaign_id bigint NOT NULL REFERENCES campaign, spend_date date NOT NULL, spend numeric(14,2) NOT NULL CHECK(spend>=0), impressions bigint NOT NULL CHECK(impressions>=0), clicks bigint NOT NULL CHECK(clicks>=0 AND clicks<=impressions), PRIMARY KEY(campaign_id,spend_date));
CREATE TABLE IF NOT EXISTS customer (customer_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, phone text UNIQUE, email text, state text);
CREATE TABLE IF NOT EXISTS lead (lead_pk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, lead_id text NOT NULL, customer_id bigint NOT NULL REFERENCES customer, campaign_id bigint REFERENCES campaign, created_at timestamptz NOT NULL, source_legacy_id bigint NOT NULL UNIQUE);
CREATE TABLE IF NOT EXISTS category (category_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, name text NOT NULL, parent_id bigint REFERENCES category, UNIQUE NULLS NOT DISTINCT(parent_id,name));
CREATE TABLE IF NOT EXISTS product (sku text PRIMARY KEY, name text NOT NULL, category_id bigint NOT NULL REFERENCES category);
CREATE TABLE IF NOT EXISTS orders (order_id text PRIMARY KEY, customer_id bigint NOT NULL REFERENCES customer, ordered_at timestamptz NOT NULL, status text NOT NULL CHECK(status IN ('paid','shipped','cancelled','returned','pending')), payment_mode text NOT NULL, source_legacy_id bigint UNIQUE);
CREATE TABLE IF NOT EXISTS order_item (order_id text NOT NULL REFERENCES orders, line_no smallint NOT NULL, sku text NOT NULL REFERENCES product, qty integer NOT NULL CHECK(qty>0), unit_price numeric(12,2) NOT NULL CHECK(unit_price>=0), gst_rate numeric(5,2) NOT NULL CHECK(gst_rate BETWEEN 0 AND 100), PRIMARY KEY(order_id,line_no));
-- Explicit raw shape keeps source strings so malformed values remain auditable.
CREATE TABLE IF NOT EXISTS legacy_stage (id bigint,record_date text,platform text,campaign_name text,ad_spend text,impressions text,clicks text,lead_id text,lead_name text,lead_phone text,lead_email text,lead_created_at text,order_id text,order_date text,customer_state text,product_sku text,product_name text,category_path text,qty text,unit_price text,gst_percent text,order_total text,payment_mode text,order_status text);
CREATE TABLE IF NOT EXISTS migration_reject (legacy_id bigint, payload jsonb NOT NULL, reason text NOT NULL, rejected_at timestamptz NOT NULL DEFAULT now());
