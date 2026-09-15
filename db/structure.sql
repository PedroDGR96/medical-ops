SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: assign_business_id_from_guc(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.assign_business_id_from_guc() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.business_id := current_setting('app.business_id')::uuid;
  RETURN NEW;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: active_storage_attachments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_attachments (
    id bigint NOT NULL,
    name character varying NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    blob_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_attachments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_attachments_id_seq OWNED BY public.active_storage_attachments.id;


--
-- Name: active_storage_blobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_blobs (
    id bigint NOT NULL,
    key character varying NOT NULL,
    filename character varying NOT NULL,
    content_type character varying,
    metadata text,
    service_name character varying NOT NULL,
    byte_size bigint NOT NULL,
    checksum character varying,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_blobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_blobs_id_seq OWNED BY public.active_storage_blobs.id;


--
-- Name: active_storage_variant_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_variant_records (
    id bigint NOT NULL,
    blob_id bigint NOT NULL,
    variation_digest character varying NOT NULL
);


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_variant_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_variant_records_id_seq OWNED BY public.active_storage_variant_records.id;


--
-- Name: appointments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.appointments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    patient_id uuid NOT NULL,
    doctor_id uuid NOT NULL,
    starts_at timestamp(6) without time zone NOT NULL,
    duration_minutes integer DEFAULT 30 NOT NULL,
    status character varying DEFAULT 'scheduled'::character varying NOT NULL,
    reason character varying,
    notes text,
    cancelled_at timestamp(6) without time zone,
    discarded_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT appointments_duration_is_positive CHECK ((duration_minutes > 0)),
    CONSTRAINT appointments_status_is_valid CHECK (((status)::text = ANY (ARRAY[('scheduled'::character varying)::text, ('confirmed'::character varying)::text, ('completed'::character varying)::text, ('cancelled'::character varying)::text, ('no_show'::character varying)::text])))
);

ALTER TABLE ONLY public.appointments FORCE ROW LEVEL SECURITY;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    action character varying NOT NULL,
    resource character varying NOT NULL,
    resource_id character varying,
    actor_id uuid,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.audit_logs FORCE ROW LEVEL SECURITY;


--
-- Name: businesses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.businesses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying NOT NULL,
    settings jsonb DEFAULT '{}'::jsonb NOT NULL,
    currency character varying DEFAULT 'BRL'::character varying NOT NULL,
    timezone character varying DEFAULT 'America/Sao_Paulo'::character varying NOT NULL,
    active boolean DEFAULT true NOT NULL,
    discarded_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    integration_adapter_mode character varying DEFAULT 'mock'::character varying NOT NULL
);


--
-- Name: consent_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.consent_records (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    user_id uuid,
    data_subject_email character varying,
    consent_type character varying NOT NULL,
    consent_version character varying NOT NULL,
    consent_text_hash character varying NOT NULL,
    granted boolean DEFAULT true NOT NULL,
    ip_address character varying,
    user_agent character varying,
    withdrawn_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.consent_records FORCE ROW LEVEL SECURITY;


--
-- Name: data_subject_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.data_subject_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    user_id uuid,
    data_subject_email character varying NOT NULL,
    request_type character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    description text,
    response_notes text,
    deadline_at timestamp(6) without time zone NOT NULL,
    completed_at timestamp(6) without time zone,
    ip_address character varying,
    user_agent character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.data_subject_requests FORCE ROW LEVEL SECURITY;


--
-- Name: encounters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.encounters (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    patient_id uuid NOT NULL,
    doctor_id uuid NOT NULL,
    appointment_id uuid,
    occurred_at timestamp(6) without time zone NOT NULL,
    anamnesis text,
    diagnosis text,
    prescription text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    pain_scale smallint,
    allergies_confirmed boolean DEFAULT false NOT NULL,
    medications_reviewed boolean DEFAULT false NOT NULL,
    vital_signs_recorded boolean DEFAULT false NOT NULL,
    consent_given boolean DEFAULT false NOT NULL,
    symptoms_onset character varying,
    discharge_diagnosis text,
    discharge_medications text,
    discharge_instructions text,
    follow_up_date date,
    discharge_type character varying,
    discharge_signed_at timestamp(6) without time zone,
    discharge_signed_by_id uuid,
    CONSTRAINT encounters_pain_scale_range CHECK (((pain_scale IS NULL) OR ((pain_scale >= 0) AND (pain_scale <= 10))))
);

ALTER TABLE ONLY public.encounters FORCE ROW LEVEL SECURITY;


--
-- Name: integration_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.integration_settings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    provider_key character varying NOT NULL,
    credentials jsonb DEFAULT '{}'::jsonb,
    enabled boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.integration_settings FORCE ROW LEVEL SECURITY;


--
-- Name: patients; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.patients (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    full_name character varying NOT NULL,
    cpf character varying,
    birth_date date,
    phone character varying,
    email character varying,
    notes text,
    discarded_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.patients FORCE ROW LEVEL SECURITY;


--
-- Name: privacy_incidents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.privacy_incidents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    title character varying NOT NULL,
    description text NOT NULL,
    severity character varying DEFAULT 'low'::character varying NOT NULL,
    status character varying DEFAULT 'detected'::character varying NOT NULL,
    affected_data_categories text[] DEFAULT '{}'::text[],
    affected_subjects_count integer DEFAULT 0,
    anpd_notified_at timestamp(6) without time zone,
    anpd_notification_deadline timestamp(6) without time zone,
    subjects_notified_at timestamp(6) without time zone,
    remediation_notes text,
    detected_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.privacy_incidents FORCE ROW LEVEL SECURITY;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tokens (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    user_id uuid NOT NULL,
    scope character varying NOT NULL,
    name character varying NOT NULL,
    token_digest character varying NOT NULL,
    expires_at timestamp(6) without time zone,
    last_used_at timestamp(6) without time zone,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    name character varying NOT NULL,
    email character varying NOT NULL,
    role character varying DEFAULT 'owner'::character varying NOT NULL,
    encrypted_password character varying DEFAULT ''::character varying NOT NULL,
    reset_password_token character varying,
    reset_password_sent_at timestamp(6) without time zone,
    sign_in_count integer DEFAULT 0 NOT NULL,
    current_sign_in_at timestamp(6) without time zone,
    last_sign_in_at timestamp(6) without time zone,
    current_sign_in_ip character varying,
    last_sign_in_ip character varying,
    failed_attempts integer DEFAULT 0 NOT NULL,
    unlock_token character varying,
    locked_at timestamp(6) without time zone,
    active boolean DEFAULT true NOT NULL,
    force_password_change boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT users_role_is_valid CHECK (((role)::text = ANY (ARRAY[('owner'::character varying)::text, ('admin'::character varying)::text, ('receptionist'::character varying)::text, ('doctor'::character varying)::text])))
);


--
-- Name: vital_signs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vital_signs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid NOT NULL,
    encounter_id uuid NOT NULL,
    measured_at timestamp(6) without time zone NOT NULL,
    blood_pressure_systolic integer,
    blood_pressure_diastolic integer,
    heart_rate integer,
    temperature numeric(4,1),
    weight numeric(5,1),
    height numeric(5,1),
    oxygen_saturation integer,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.vital_signs FORCE ROW LEVEL SECURITY;


--
-- Name: active_storage_attachments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN id SET DEFAULT nextval('public.active_storage_attachments_id_seq'::regclass);


--
-- Name: active_storage_blobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN id SET DEFAULT nextval('public.active_storage_blobs_id_seq'::regclass);


--
-- Name: active_storage_variant_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN id SET DEFAULT nextval('public.active_storage_variant_records_id_seq'::regclass);


--
-- Name: active_storage_attachments active_storage_attachments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT active_storage_attachments_pkey PRIMARY KEY (id);


--
-- Name: active_storage_blobs active_storage_blobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs
    ADD CONSTRAINT active_storage_blobs_pkey PRIMARY KEY (id);


--
-- Name: active_storage_variant_records active_storage_variant_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT active_storage_variant_records_pkey PRIMARY KEY (id);


--
-- Name: appointments appointments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appointments
    ADD CONSTRAINT appointments_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: businesses businesses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.businesses
    ADD CONSTRAINT businesses_pkey PRIMARY KEY (id);


--
-- Name: consent_records consent_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consent_records
    ADD CONSTRAINT consent_records_pkey PRIMARY KEY (id);


--
-- Name: data_subject_requests data_subject_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_subject_requests
    ADD CONSTRAINT data_subject_requests_pkey PRIMARY KEY (id);


--
-- Name: encounters encounters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT encounters_pkey PRIMARY KEY (id);


--
-- Name: integration_settings integration_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.integration_settings
    ADD CONSTRAINT integration_settings_pkey PRIMARY KEY (id);


--
-- Name: patients patients_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patients
    ADD CONSTRAINT patients_pkey PRIMARY KEY (id);


--
-- Name: privacy_incidents privacy_incidents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.privacy_incidents
    ADD CONSTRAINT privacy_incidents_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: tokens tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tokens
    ADD CONSTRAINT tokens_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: vital_signs vital_signs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vital_signs
    ADD CONSTRAINT vital_signs_pkey PRIMARY KEY (id);


--
-- Name: idx_consent_records_on_biz_email_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_consent_records_on_biz_email_type ON public.consent_records USING btree (business_id, data_subject_email, consent_type);


--
-- Name: idx_dsr_on_deadline_pending; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dsr_on_deadline_pending ON public.data_subject_requests USING btree (deadline_at) WHERE ((status)::text = 'pending'::text);


--
-- Name: idx_on_business_id_encounter_id_measured_at_d90c532691; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_business_id_encounter_id_measured_at_d90c532691 ON public.vital_signs USING btree (business_id, encounter_id, measured_at);


--
-- Name: index_active_storage_attachments_on_blob_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_storage_attachments_on_blob_id ON public.active_storage_attachments USING btree (blob_id);


--
-- Name: index_active_storage_attachments_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_attachments_uniqueness ON public.active_storage_attachments USING btree (record_type, record_id, name, blob_id);


--
-- Name: index_active_storage_blobs_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_blobs_on_key ON public.active_storage_blobs USING btree (key);


--
-- Name: index_active_storage_variant_records_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_variant_records_uniqueness ON public.active_storage_variant_records USING btree (blob_id, variation_digest);


--
-- Name: index_appointments_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_appointments_on_business_id ON public.appointments USING btree (business_id);


--
-- Name: index_appointments_on_business_id_and_starts_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_appointments_on_business_id_and_starts_at ON public.appointments USING btree (business_id, starts_at);


--
-- Name: index_appointments_on_doctor_and_starts_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_appointments_on_doctor_and_starts_at ON public.appointments USING btree (doctor_id, starts_at);


--
-- Name: index_appointments_on_doctor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_appointments_on_doctor_id ON public.appointments USING btree (doctor_id);


--
-- Name: index_appointments_on_patient_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_appointments_on_patient_id ON public.appointments USING btree (patient_id);


--
-- Name: index_audit_logs_on_action; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_action ON public.audit_logs USING btree (action);


--
-- Name: index_audit_logs_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_business_id ON public.audit_logs USING btree (business_id);


--
-- Name: index_audit_logs_on_business_id_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_business_id_and_created_at ON public.audit_logs USING btree (business_id, created_at);


--
-- Name: index_consent_records_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_consent_records_on_business_id ON public.consent_records USING btree (business_id);


--
-- Name: index_consent_records_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_consent_records_on_user_id ON public.consent_records USING btree (user_id);


--
-- Name: index_data_subject_requests_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_data_subject_requests_on_business_id ON public.data_subject_requests USING btree (business_id);


--
-- Name: index_data_subject_requests_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_data_subject_requests_on_user_id ON public.data_subject_requests USING btree (user_id);


--
-- Name: index_encounters_on_appointment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_encounters_on_appointment_id ON public.encounters USING btree (appointment_id);


--
-- Name: index_encounters_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_encounters_on_business_id ON public.encounters USING btree (business_id);


--
-- Name: index_encounters_on_business_id_and_occurred_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_encounters_on_business_id_and_occurred_at ON public.encounters USING btree (business_id, occurred_at);


--
-- Name: index_encounters_on_doctor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_encounters_on_doctor_id ON public.encounters USING btree (doctor_id);


--
-- Name: index_encounters_on_patient_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_encounters_on_patient_id ON public.encounters USING btree (patient_id);


--
-- Name: index_encounters_on_patient_id_and_occurred_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_encounters_on_patient_id_and_occurred_at ON public.encounters USING btree (patient_id, occurred_at);


--
-- Name: index_integration_settings_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_integration_settings_on_business_id ON public.integration_settings USING btree (business_id);


--
-- Name: index_integration_settings_on_business_id_and_provider_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_integration_settings_on_business_id_and_provider_key ON public.integration_settings USING btree (business_id, provider_key);


--
-- Name: index_patients_on_business_and_cpf_live; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_patients_on_business_and_cpf_live ON public.patients USING btree (business_id, cpf) WHERE (discarded_at IS NULL);


--
-- Name: index_patients_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_patients_on_business_id ON public.patients USING btree (business_id);


--
-- Name: index_patients_on_business_id_and_full_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_patients_on_business_id_and_full_name ON public.patients USING btree (business_id, full_name);


--
-- Name: index_privacy_incidents_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_privacy_incidents_on_business_id ON public.privacy_incidents USING btree (business_id);


--
-- Name: index_tokens_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_tokens_on_business_id ON public.tokens USING btree (business_id);


--
-- Name: index_tokens_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_tokens_on_token_digest ON public.tokens USING btree (token_digest);


--
-- Name: index_tokens_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_tokens_on_user_id ON public.tokens USING btree (user_id);


--
-- Name: index_users_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_business_id ON public.users USING btree (business_id);


--
-- Name: index_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_email ON public.users USING btree (email);


--
-- Name: index_users_on_reset_password_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_reset_password_token ON public.users USING btree (reset_password_token);


--
-- Name: index_users_on_unlock_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_unlock_token ON public.users USING btree (unlock_token);


--
-- Name: index_vital_signs_on_business_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_vital_signs_on_business_id ON public.vital_signs USING btree (business_id);


--
-- Name: index_vital_signs_on_encounter_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_vital_signs_on_encounter_id ON public.vital_signs USING btree (encounter_id);


--
-- Name: appointments appointments_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER appointments_set_business_id BEFORE INSERT ON public.appointments FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: audit_logs audit_logs_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER audit_logs_set_business_id BEFORE INSERT ON public.audit_logs FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: consent_records consent_records_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER consent_records_set_business_id BEFORE INSERT ON public.consent_records FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: data_subject_requests data_subject_requests_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER data_subject_requests_set_business_id BEFORE INSERT ON public.data_subject_requests FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: encounters encounters_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER encounters_set_business_id BEFORE INSERT ON public.encounters FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: integration_settings integration_settings_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER integration_settings_set_business_id BEFORE INSERT ON public.integration_settings FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: patients patients_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER patients_set_business_id BEFORE INSERT ON public.patients FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: privacy_incidents privacy_incidents_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER privacy_incidents_set_business_id BEFORE INSERT ON public.privacy_incidents FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: vital_signs vital_signs_set_business_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER vital_signs_set_business_id BEFORE INSERT ON public.vital_signs FOR EACH ROW EXECUTE FUNCTION public.assign_business_id_from_guc();


--
-- Name: encounters fk_rails_07f0e3544e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT fk_rails_07f0e3544e FOREIGN KEY (appointment_id) REFERENCES public.appointments(id);


--
-- Name: integration_settings fk_rails_10f8876694; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.integration_settings
    ADD CONSTRAINT fk_rails_10f8876694 FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: consent_records fk_rails_282f08b4f7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consent_records
    ADD CONSTRAINT fk_rails_282f08b4f7 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: encounters fk_rails_48f5b41c23; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT fk_rails_48f5b41c23 FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: patients fk_rails_4912b05ba8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patients
    ADD CONSTRAINT fk_rails_4912b05ba8 FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: consent_records fk_rails_57c104c14a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consent_records
    ADD CONSTRAINT fk_rails_57c104c14a FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: appointments fk_rails_589d62205e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appointments
    ADD CONSTRAINT fk_rails_589d62205e FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: audit_logs fk_rails_5973e49273; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT fk_rails_5973e49273 FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: vital_signs fk_rails_61a048ba6a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vital_signs
    ADD CONSTRAINT fk_rails_61a048ba6a FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: data_subject_requests fk_rails_63ad2f354d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_subject_requests
    ADD CONSTRAINT fk_rails_63ad2f354d FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: encounters fk_rails_845a4707b5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT fk_rails_845a4707b5 FOREIGN KEY (doctor_id) REFERENCES public.users(id);


--
-- Name: appointments fk_rails_8db8e1e8a5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appointments
    ADD CONSTRAINT fk_rails_8db8e1e8a5 FOREIGN KEY (doctor_id) REFERENCES public.users(id);


--
-- Name: active_storage_variant_records fk_rails_993965df05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT fk_rails_993965df05 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: tokens fk_rails_ac8a5d0441; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tokens
    ADD CONSTRAINT fk_rails_ac8a5d0441 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: active_storage_attachments fk_rails_c3b3935057; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT fk_rails_c3b3935057 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: appointments fk_rails_c63da04ab4; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appointments
    ADD CONSTRAINT fk_rails_c63da04ab4 FOREIGN KEY (patient_id) REFERENCES public.patients(id);


--
-- Name: privacy_incidents fk_rails_cacac7d798; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.privacy_incidents
    ADD CONSTRAINT fk_rails_cacac7d798 FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: tokens fk_rails_ceb21ae632; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tokens
    ADD CONSTRAINT fk_rails_ceb21ae632 FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: data_subject_requests fk_rails_d83c35524b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_subject_requests
    ADD CONSTRAINT fk_rails_d83c35524b FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: encounters fk_rails_e544d3025e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT fk_rails_e544d3025e FOREIGN KEY (patient_id) REFERENCES public.patients(id);


--
-- Name: vital_signs fk_rails_f3043c375b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vital_signs
    ADD CONSTRAINT fk_rails_f3043c375b FOREIGN KEY (encounter_id) REFERENCES public.encounters(id);


--
-- Name: users fk_rails_ffa8fa13ef; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT fk_rails_ffa8fa13ef FOREIGN KEY (business_id) REFERENCES public.businesses(id);


--
-- Name: appointments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;

--
-- Name: audit_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: consent_records; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.consent_records ENABLE ROW LEVEL SECURITY;

--
-- Name: data_subject_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.data_subject_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: encounters; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.encounters ENABLE ROW LEVEL SECURITY;

--
-- Name: integration_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.integration_settings ENABLE ROW LEVEL SECURITY;

--
-- Name: patients; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.patients ENABLE ROW LEVEL SECURITY;

--
-- Name: privacy_incidents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.privacy_incidents ENABLE ROW LEVEL SECURITY;

--
-- Name: appointments tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.appointments USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: audit_logs tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.audit_logs USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: consent_records tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.consent_records USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: data_subject_requests tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.data_subject_requests USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: encounters tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.encounters USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: integration_settings tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.integration_settings USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: patients tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.patients USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: privacy_incidents tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.privacy_incidents USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: vital_signs tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.vital_signs USING ((business_id = (current_setting('app.business_id'::text))::uuid)) WITH CHECK ((business_id = (current_setting('app.business_id'::text))::uuid));


--
-- Name: vital_signs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.vital_signs ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20260914020000'),
('20260914010000'),
('20260902000000'),
('20260826040000'),
('20260825160000'),
('20260825150000'),
('20260825140000'),
('20260825120000'),
('20260824120000'),
('20260823120100'),
('20260823120000');

