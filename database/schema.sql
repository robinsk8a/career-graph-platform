--
-- PostgreSQL database dump
--

\restrict careergraph

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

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
-- Name: career; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA career;


--
-- Name: email_type; Type: DOMAIN; Schema: career; Owner: -
--

CREATE DOMAIN career.email_type AS text
	CONSTRAINT email_is_normalized CHECK ((VALUE = lower(TRIM(BOTH FROM VALUE))))
	CONSTRAINT email_length CHECK ((char_length(VALUE) < 255))
	CONSTRAINT valid_email_format CHECK ((VALUE ~* '^[A-Za-z0-9._+%-]+@[A-Za-z0-9.-]+[.][A-Za-z]+$'::text));


--
-- Name: slug_type; Type: DOMAIN; Schema: career; Owner: -
--

CREATE DOMAIN career.slug_type AS text
	CONSTRAINT valid_slug CHECK ((VALUE ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'::text));


--
-- Name: url_type; Type: DOMAIN; Schema: career; Owner: -
--

CREATE DOMAIN career.url_type AS text
	CONSTRAINT valid_url CHECK ((VALUE ~* '^https?://'::text));


--
-- Name: valid_text_type; Type: DOMAIN; Schema: career; Owner: -
--

CREATE DOMAIN career.valid_text_type AS text
	CONSTRAINT name_not_empty CHECK ((TRIM(BOTH FROM VALUE) <> ''::text));


--
-- Name: visibility_type; Type: DOMAIN; Schema: career; Owner: -
--

CREATE DOMAIN career.visibility_type AS text
	CONSTRAINT valid_visibility_level CHECK ((VALUE = ANY (ARRAY['public'::text, 'unlisted'::text, 'private'::text])));


--
-- Name: prevent_project_hierarchy_cycle(); Type: FUNCTION; Schema: career; Owner: -
--

CREATE FUNCTION career.prevent_project_hierarchy_cycle() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'career', 'pg_temp'
    AS $$
DECLARE
    ancestor_cursor UUID := NEW.parent_id;
    traversal_depth INT := 0;
    max_depth INT := 20; -- Guardrail for maximum hierarchy depth
BEGIN
    -- Prevent direct self-reference
    IF NEW.id = NEW.parent_id THEN
        RAISE EXCEPTION 'A project cannot be its own parent (id: %).', NEW.id;
    END IF;

    -- Walk up the tree to verify NEW.id is not in the ancestor path
    WHILE ancestor_cursor IS NOT NULL LOOP
        IF ancestor_cursor = NEW.id THEN
            RAISE EXCEPTION 'Cyclic hierarchy detected: Project % is already an ancestor of %', NEW.id, NEW.parent_id;
        END IF;

        traversal_depth := traversal_depth + 1;
        IF traversal_depth > max_depth THEN
            RAISE EXCEPTION 'Maximum project nesting depth (%) exceeded.', max_depth;
        END IF;

        SELECT parent_id INTO ancestor_cursor 
        FROM projects 
        WHERE id = ancestor_cursor;
    END LOOP;

    RETURN NEW;
END;
$$;


--
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: career; Owner: -
--

CREATE FUNCTION career.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'career', 'pg_temp'
    AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: certifications; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.certifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    name career.valid_text_type NOT NULL,
    issuing_organization career.valid_text_type NOT NULL,
    credential_url career.url_type,
    issue_date date NOT NULL,
    expiration_date date,
    is_current boolean DEFAULT true NOT NULL,
    description text,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    visibility_level career.visibility_type DEFAULT 'private'::text NOT NULL,
    CONSTRAINT valid_dates CHECK (((expiration_date IS NULL) OR (issue_date <= expiration_date)))
);


--
-- Name: certifications_skills; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.certifications_skills (
    certification_id uuid NOT NULL,
    skill_id uuid NOT NULL,
    skill_relevance_weight integer DEFAULT 5 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_cert_skill_weight CHECK (((skill_relevance_weight >= 1) AND (skill_relevance_weight <= 10)))
);


--
-- Name: certifications_technologies; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.certifications_technologies (
    certification_id uuid NOT NULL,
    technology_id uuid NOT NULL,
    tech_relevance_weight integer DEFAULT 5 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_cert_tech_weight CHECK (((tech_relevance_weight >= 1) AND (tech_relevance_weight <= 10)))
);


--
-- Name: educations; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.educations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    institution career.valid_text_type NOT NULL,
    degree career.valid_text_type NOT NULL,
    field_of_study career.valid_text_type,
    start_date date NOT NULL,
    end_date date,
    is_current boolean DEFAULT false NOT NULL,
    description text,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    visibility_level career.visibility_type DEFAULT 'private'::text NOT NULL,
    CONSTRAINT valid_current_status CHECK ((((is_current = true) AND (end_date IS NULL)) OR (is_current = false))),
    CONSTRAINT valid_dates CHECK (((end_date IS NULL) OR (start_date <= end_date)))
);


--
-- Name: educations_skills; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.educations_skills (
    education_id uuid NOT NULL,
    skill_id uuid NOT NULL,
    skill_relevance_weight integer DEFAULT 5 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_edu_skill_weight CHECK (((skill_relevance_weight >= 1) AND (skill_relevance_weight <= 10)))
);


--
-- Name: educations_technologies; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.educations_technologies (
    education_id uuid NOT NULL,
    technology_id uuid NOT NULL,
    tech_relevance_weight integer DEFAULT 5 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_edu_tech_weight CHECK (((tech_relevance_weight >= 1) AND (tech_relevance_weight <= 10)))
);


--
-- Name: experiences; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.experiences (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    company career.valid_text_type NOT NULL,
    role career.valid_text_type NOT NULL,
    description text,
    start_date date NOT NULL,
    end_date date,
    is_current boolean DEFAULT false NOT NULL,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    visibility_level career.visibility_type DEFAULT 'private'::text NOT NULL,
    CONSTRAINT valid_current_status CHECK ((((is_current = true) AND (end_date IS NULL)) OR (is_current = false))),
    CONSTRAINT valid_dates CHECK (((end_date IS NULL) OR (start_date <= end_date)))
);


--
-- Name: experiences_skills; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.experiences_skills (
    experience_id uuid NOT NULL,
    skill_id uuid NOT NULL,
    skill_relevance_weight integer DEFAULT 5 NOT NULL,
    skill_mastery_level integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_exp_skill_mastery_level CHECK (((skill_mastery_level >= 1) AND (skill_mastery_level <= 5))),
    CONSTRAINT valid_exp_skill_weight CHECK (((skill_relevance_weight >= 1) AND (skill_relevance_weight <= 10)))
);


--
-- Name: experiences_technologies; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.experiences_technologies (
    experience_id uuid NOT NULL,
    technology_id uuid NOT NULL,
    tech_relevance_weight integer DEFAULT 5 NOT NULL,
    tech_mastery_level integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_exp_tech_mastery_level CHECK (((tech_mastery_level >= 1) AND (tech_mastery_level <= 5))),
    CONSTRAINT valid_exp_tech_weight CHECK (((tech_relevance_weight >= 1) AND (tech_relevance_weight <= 10)))
);


--
-- Name: languages; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.languages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    language career.valid_text_type NOT NULL,
    proficiency text NOT NULL,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    visibility_level career.visibility_type DEFAULT 'private'::text NOT NULL,
    CONSTRAINT valid_proficiency CHECK ((proficiency = ANY (ARRAY['native'::text, 'fluent'::text, 'advanced'::text, 'intermediate'::text, 'beginner'::text])))
);


--
-- Name: master_career_paths; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.master_career_paths (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    title career.valid_text_type NOT NULL,
    slug career.slug_type NOT NULL,
    headline career.valid_text_type,
    summary text,
    is_primary boolean DEFAULT false NOT NULL,
    visibility_level career.visibility_type DEFAULT 'private'::text NOT NULL,
    share_token uuid DEFAULT gen_random_uuid() NOT NULL,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: master_paths_pillars; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.master_paths_pillars (
    master_career_path_id uuid NOT NULL,
    pillar_id uuid NOT NULL,
    emphasis_weight integer DEFAULT 5 NOT NULL,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    user_id uuid NOT NULL,
    CONSTRAINT valid_master_pillar_emphasis CHECK (((emphasis_weight >= 1) AND (emphasis_weight <= 10)))
);


--
-- Name: pillars_projects; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.pillars_projects (
    pillar_id uuid NOT NULL,
    project_id uuid NOT NULL,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    is_pinned boolean DEFAULT false NOT NULL,
    relevance_weight integer DEFAULT 5 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    user_id uuid NOT NULL,
    CONSTRAINT valid_pillar_project_relevance CHECK (((relevance_weight >= 1) AND (relevance_weight <= 10)))
);


--
-- Name: pillars_skills; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.pillars_skills (
    pillar_id uuid NOT NULL,
    skill_id uuid NOT NULL,
    importance_weight integer DEFAULT 5 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_pillar_skill_weight CHECK (((importance_weight >= 1) AND (importance_weight <= 10)))
);


--
-- Name: pillars_technologies; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.pillars_technologies (
    pillar_id uuid NOT NULL,
    technology_id uuid NOT NULL,
    importance_weight integer DEFAULT 5 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_pillar_tech_weight CHECK (((importance_weight >= 1) AND (importance_weight <= 10)))
);


--
-- Name: professional_pillars; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.professional_pillars (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    title career.valid_text_type NOT NULL,
    slug career.slug_type NOT NULL,
    summary text,
    visibility_level career.visibility_type DEFAULT 'private'::text NOT NULL,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: projects; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    parent_id uuid,
    title career.valid_text_type NOT NULL,
    description text,
    start_date date NOT NULL,
    end_date date,
    is_current boolean DEFAULT false NOT NULL,
    project_type text DEFAULT 'component'::text NOT NULL,
    display_mode text DEFAULT 'public_standalone'::text NOT NULL,
    visibility_level career.visibility_type DEFAULT 'private'::text NOT NULL,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    custom_data jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_current_status CHECK ((((is_current = true) AND (end_date IS NULL)) OR (is_current = false))),
    CONSTRAINT valid_dates CHECK (((end_date IS NULL) OR (start_date <= end_date))),
    CONSTRAINT valid_display_mode CHECK ((display_mode = ANY (ARRAY['public_standalone'::text, 'nested_only'::text, 'archived'::text]))),
    CONSTRAINT valid_project_type CHECK ((project_type = ANY (ARRAY['system'::text, 'component'::text, 'milestone'::text])))
);


--
-- Name: projects_skills; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.projects_skills (
    project_id uuid NOT NULL,
    skill_id uuid NOT NULL,
    skill_relevance_weight integer DEFAULT 5 NOT NULL,
    skill_mastery_level integer,
    skill_feature_rank integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_skill_feature_rank CHECK (((skill_feature_rank >= 1) AND (skill_feature_rank <= 5))),
    CONSTRAINT valid_skill_mastery_level CHECK (((skill_mastery_level >= 1) AND (skill_mastery_level <= 5))),
    CONSTRAINT valid_skill_weight CHECK (((skill_relevance_weight >= 1) AND (skill_relevance_weight <= 10)))
);


--
-- Name: projects_technologies; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.projects_technologies (
    project_id uuid NOT NULL,
    technology_id uuid NOT NULL,
    tech_relevance_weight integer DEFAULT 5 NOT NULL,
    tech_mastery_level integer,
    tech_feature_rank integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_tech_feature_rank CHECK (((tech_feature_rank >= 1) AND (tech_feature_rank <= 5))),
    CONSTRAINT valid_tech_mastery_level CHECK (((tech_mastery_level >= 1) AND (tech_mastery_level <= 5))),
    CONSTRAINT valid_tech_weight CHECK (((tech_relevance_weight >= 1) AND (tech_relevance_weight <= 10)))
);


--
-- Name: publications; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.publications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    title career.valid_text_type NOT NULL,
    publication_type text NOT NULL,
    publication_date date NOT NULL,
    url career.url_type,
    description text,
    visibility_level career.visibility_type DEFAULT 'private'::text NOT NULL,
    sort_order double precision DEFAULT 0.0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_publication_type CHECK ((publication_type = ANY (ARRAY['article'::text, 'book'::text, 'blog_post'::text, 'patent'::text, 'whitepaper'::text])))
);


--
-- Name: skills; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.skills (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name career.valid_text_type NOT NULL,
    slug career.slug_type NOT NULL,
    category text NOT NULL,
    description text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_skill_category CHECK ((category = ANY (ARRAY['soft_skill'::text, 'methodology'::text, 'design'::text, 'tool'::text])))
);


--
-- Name: technologies; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.technologies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name career.valid_text_type NOT NULL,
    slug career.slug_type NOT NULL,
    category text NOT NULL,
    description text,
    icon_url career.url_type,
    official_docs_url career.url_type,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_tech_category CHECK ((category = ANY (ARRAY['language'::text, 'framework'::text, 'database'::text, 'devops_cloud'::text, 'tool'::text])))
);


--
-- Name: users; Type: TABLE; Schema: career; Owner: -
--

CREATE TABLE career.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    username text NOT NULL,
    email career.email_type NOT NULL,
    avatar_url career.url_type,
    full_name career.valid_text_type NOT NULL,
    preferred_name career.valid_text_type,
    social_links jsonb DEFAULT '{}'::jsonb NOT NULL,
    password_hash text,
    auth_provider text DEFAULT 'local'::text NOT NULL,
    provider_id text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT valid_auth_credentials CHECK ((((auth_provider = 'local'::text) AND (password_hash IS NOT NULL)) OR ((auth_provider <> 'local'::text) AND (provider_id IS NOT NULL)))),
    CONSTRAINT valid_name CHECK ((username ~ '^[a-z0-9_]{3,30}$'::text)),
    CONSTRAINT valid_provider CHECK ((auth_provider = ANY (ARRAY['local'::text, 'google'::text, 'github'::text, 'linkedin'::text])))
);


--
-- Name: certifications certifications_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.certifications
    ADD CONSTRAINT certifications_pkey PRIMARY KEY (id);


--
-- Name: certifications_skills certifications_skills_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.certifications_skills
    ADD CONSTRAINT certifications_skills_pkey PRIMARY KEY (certification_id, skill_id);


--
-- Name: certifications_technologies certifications_technologies_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.certifications_technologies
    ADD CONSTRAINT certifications_technologies_pkey PRIMARY KEY (certification_id, technology_id);


--
-- Name: educations educations_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.educations
    ADD CONSTRAINT educations_pkey PRIMARY KEY (id);


--
-- Name: educations_skills educations_skills_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.educations_skills
    ADD CONSTRAINT educations_skills_pkey PRIMARY KEY (education_id, skill_id);


--
-- Name: educations_technologies educations_technologies_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.educations_technologies
    ADD CONSTRAINT educations_technologies_pkey PRIMARY KEY (education_id, technology_id);


--
-- Name: experiences experiences_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.experiences
    ADD CONSTRAINT experiences_pkey PRIMARY KEY (id);


--
-- Name: experiences_skills experiences_skills_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.experiences_skills
    ADD CONSTRAINT experiences_skills_pkey PRIMARY KEY (experience_id, skill_id);


--
-- Name: experiences_technologies experiences_technologies_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.experiences_technologies
    ADD CONSTRAINT experiences_technologies_pkey PRIMARY KEY (experience_id, technology_id);


--
-- Name: languages languages_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.languages
    ADD CONSTRAINT languages_pkey PRIMARY KEY (id);


--
-- Name: master_career_paths master_career_paths_id_user_unique; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.master_career_paths
    ADD CONSTRAINT master_career_paths_id_user_unique UNIQUE (id, user_id);


--
-- Name: master_career_paths master_career_paths_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.master_career_paths
    ADD CONSTRAINT master_career_paths_pkey PRIMARY KEY (id);


--
-- Name: master_career_paths master_career_paths_share_token_unique; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.master_career_paths
    ADD CONSTRAINT master_career_paths_share_token_unique UNIQUE (share_token);


--
-- Name: master_paths_pillars master_paths_pillars_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.master_paths_pillars
    ADD CONSTRAINT master_paths_pillars_pkey PRIMARY KEY (master_career_path_id, pillar_id);


--
-- Name: pillars_projects pillars_projects_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_projects
    ADD CONSTRAINT pillars_projects_pkey PRIMARY KEY (pillar_id, project_id);


--
-- Name: pillars_skills pillars_skills_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_skills
    ADD CONSTRAINT pillars_skills_pkey PRIMARY KEY (pillar_id, skill_id);


--
-- Name: pillars_technologies pillars_technologies_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_technologies
    ADD CONSTRAINT pillars_technologies_pkey PRIMARY KEY (pillar_id, technology_id);


--
-- Name: professional_pillars professional_pillars_id_user_unique; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.professional_pillars
    ADD CONSTRAINT professional_pillars_id_user_unique UNIQUE (id, user_id);


--
-- Name: professional_pillars professional_pillars_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.professional_pillars
    ADD CONSTRAINT professional_pillars_pkey PRIMARY KEY (id);


--
-- Name: projects projects_id_user_unique; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects
    ADD CONSTRAINT projects_id_user_unique UNIQUE (id, user_id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: projects_skills projects_skills_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects_skills
    ADD CONSTRAINT projects_skills_pkey PRIMARY KEY (project_id, skill_id);


--
-- Name: projects_technologies projects_technologies_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects_technologies
    ADD CONSTRAINT projects_technologies_pkey PRIMARY KEY (project_id, technology_id);


--
-- Name: publications publications_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.publications
    ADD CONSTRAINT publications_pkey PRIMARY KEY (id);


--
-- Name: skills skills_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.skills
    ADD CONSTRAINT skills_pkey PRIMARY KEY (id);


--
-- Name: skills skills_slug_key; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.skills
    ADD CONSTRAINT skills_slug_key UNIQUE (slug);


--
-- Name: technologies technologies_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.technologies
    ADD CONSTRAINT technologies_pkey PRIMARY KEY (id);


--
-- Name: technologies technologies_slug_key; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.technologies
    ADD CONSTRAINT technologies_slug_key UNIQUE (slug);


--
-- Name: master_career_paths unique_user_master_career_path_slug; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.master_career_paths
    ADD CONSTRAINT unique_user_master_career_path_slug UNIQUE (user_id, slug);


--
-- Name: professional_pillars unique_user_pillar_slug; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.professional_pillars
    ADD CONSTRAINT unique_user_pillar_slug UNIQUE (user_id, slug);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: users users_username_key; Type: CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.users
    ADD CONSTRAINT users_username_key UNIQUE (username);


--
-- Name: certifications_user_name_org_unique; Type: INDEX; Schema: career; Owner: -
--

CREATE UNIQUE INDEX certifications_user_name_org_unique ON career.certifications USING btree (user_id, lower(TRIM(BOTH FROM name)), lower(TRIM(BOTH FROM issuing_organization)));


--
-- Name: certifications_user_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX certifications_user_sort_idx ON career.certifications USING btree (user_id, sort_order);


--
-- Name: educations_user_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX educations_user_sort_idx ON career.educations USING btree (user_id, sort_order);


--
-- Name: experiences_user_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX experiences_user_sort_idx ON career.experiences USING btree (user_id, sort_order);


--
-- Name: idx_certifications_skills_skill_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_certifications_skills_skill_id ON career.certifications_skills USING btree (skill_id);


--
-- Name: idx_certifications_technologies_tech_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_certifications_technologies_tech_id ON career.certifications_technologies USING btree (technology_id);


--
-- Name: idx_educations_skills_skill_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_educations_skills_skill_id ON career.educations_skills USING btree (skill_id);


--
-- Name: idx_educations_technologies_tech_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_educations_technologies_tech_id ON career.educations_technologies USING btree (technology_id);


--
-- Name: idx_experiences_skills_skill_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_experiences_skills_skill_id ON career.experiences_skills USING btree (skill_id);


--
-- Name: idx_experiences_technologies_tech_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_experiences_technologies_tech_id ON career.experiences_technologies USING btree (technology_id);


--
-- Name: idx_master_paths_pillars_pillar_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_master_paths_pillars_pillar_id ON career.master_paths_pillars USING btree (pillar_id);


--
-- Name: idx_pillars_projects_project_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_pillars_projects_project_id ON career.pillars_projects USING btree (project_id);


--
-- Name: idx_pillars_skills_skill_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_pillars_skills_skill_id ON career.pillars_skills USING btree (skill_id);


--
-- Name: idx_pillars_technologies_tech_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_pillars_technologies_tech_id ON career.pillars_technologies USING btree (technology_id);


--
-- Name: idx_projects_skills_skill_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_projects_skills_skill_id ON career.projects_skills USING btree (skill_id);


--
-- Name: idx_projects_technologies_tech_id; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX idx_projects_technologies_tech_id ON career.projects_technologies USING btree (technology_id);


--
-- Name: languages_user_language_unique; Type: INDEX; Schema: career; Owner: -
--

CREATE UNIQUE INDEX languages_user_language_unique ON career.languages USING btree (user_id, lower(TRIM(BOTH FROM language)));


--
-- Name: languages_user_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX languages_user_sort_idx ON career.languages USING btree (user_id, sort_order);


--
-- Name: master_career_paths_user_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX master_career_paths_user_sort_idx ON career.master_career_paths USING btree (user_id, sort_order);


--
-- Name: professional_pillars_user_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX professional_pillars_user_sort_idx ON career.professional_pillars USING btree (user_id, sort_order);


--
-- Name: projects_parent_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX projects_parent_sort_idx ON career.projects USING btree (parent_id, sort_order);


--
-- Name: projects_root_feed_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX projects_root_feed_idx ON career.projects USING btree (user_id, sort_order) WHERE ((parent_id IS NULL) AND (display_mode = 'public_standalone'::text));


--
-- Name: projects_user_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX projects_user_sort_idx ON career.projects USING btree (user_id, sort_order);


--
-- Name: publications_user_sort_idx; Type: INDEX; Schema: career; Owner: -
--

CREATE INDEX publications_user_sort_idx ON career.publications USING btree (user_id, sort_order);


--
-- Name: skills_name_unique; Type: INDEX; Schema: career; Owner: -
--

CREATE UNIQUE INDEX skills_name_unique ON career.skills USING btree (lower(TRIM(BOTH FROM name)));


--
-- Name: technologies_name_unique; Type: INDEX; Schema: career; Owner: -
--

CREATE UNIQUE INDEX technologies_name_unique ON career.technologies USING btree (lower(TRIM(BOTH FROM name)));


--
-- Name: unique_primary_master_career_path_per_user; Type: INDEX; Schema: career; Owner: -
--

CREATE UNIQUE INDEX unique_primary_master_career_path_per_user ON career.master_career_paths USING btree (user_id) WHERE (is_primary = true);


--
-- Name: unique_skill_rank_per_project; Type: INDEX; Schema: career; Owner: -
--

CREATE UNIQUE INDEX unique_skill_rank_per_project ON career.projects_skills USING btree (project_id, skill_feature_rank) WHERE (skill_feature_rank IS NOT NULL);


--
-- Name: unique_tech_rank_per_project; Type: INDEX; Schema: career; Owner: -
--

CREATE UNIQUE INDEX unique_tech_rank_per_project ON career.projects_technologies USING btree (project_id, tech_feature_rank) WHERE (tech_feature_rank IS NOT NULL);


--
-- Name: projects check_project_hierarchy_cycle; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER check_project_hierarchy_cycle BEFORE INSERT OR UPDATE OF parent_id ON career.projects FOR EACH ROW WHEN ((new.parent_id IS NOT NULL)) EXECUTE FUNCTION career.prevent_project_hierarchy_cycle();


--
-- Name: certifications_skills update_certifications_skills_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_certifications_skills_updated_at BEFORE UPDATE ON career.certifications_skills FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: certifications_technologies update_certifications_technologies_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_certifications_technologies_updated_at BEFORE UPDATE ON career.certifications_technologies FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: certifications update_certifications_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_certifications_updated_at BEFORE UPDATE ON career.certifications FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: educations_skills update_educations_skills_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_educations_skills_updated_at BEFORE UPDATE ON career.educations_skills FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: educations_technologies update_educations_technologies_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_educations_technologies_updated_at BEFORE UPDATE ON career.educations_technologies FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: educations update_educations_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_educations_updated_at BEFORE UPDATE ON career.educations FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: experiences_skills update_experiences_skills_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_experiences_skills_updated_at BEFORE UPDATE ON career.experiences_skills FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: experiences_technologies update_experiences_technologies_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_experiences_technologies_updated_at BEFORE UPDATE ON career.experiences_technologies FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: experiences update_experiences_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_experiences_updated_at BEFORE UPDATE ON career.experiences FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: languages update_languages_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_languages_updated_at BEFORE UPDATE ON career.languages FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: master_career_paths update_master_career_paths_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_master_career_paths_updated_at BEFORE UPDATE ON career.master_career_paths FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: master_paths_pillars update_master_paths_pillars_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_master_paths_pillars_updated_at BEFORE UPDATE ON career.master_paths_pillars FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: pillars_projects update_pillars_projects_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_pillars_projects_updated_at BEFORE UPDATE ON career.pillars_projects FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: pillars_skills update_pillars_skills_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_pillars_skills_updated_at BEFORE UPDATE ON career.pillars_skills FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: pillars_technologies update_pillars_technologies_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_pillars_technologies_updated_at BEFORE UPDATE ON career.pillars_technologies FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: professional_pillars update_professional_pillars_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_professional_pillars_updated_at BEFORE UPDATE ON career.professional_pillars FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: projects_skills update_projects_skills_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_projects_skills_updated_at BEFORE UPDATE ON career.projects_skills FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: projects_technologies update_projects_technologies_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_projects_technologies_updated_at BEFORE UPDATE ON career.projects_technologies FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: projects update_projects_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_projects_updated_at BEFORE UPDATE ON career.projects FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: publications update_publications_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_publications_updated_at BEFORE UPDATE ON career.publications FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: skills update_skills_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_skills_updated_at BEFORE UPDATE ON career.skills FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: technologies update_technologies_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_technologies_updated_at BEFORE UPDATE ON career.technologies FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: users update_users_updated_at; Type: TRIGGER; Schema: career; Owner: -
--

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON career.users FOR EACH ROW EXECUTE FUNCTION career.update_updated_at_column();


--
-- Name: certifications_skills certifications_skills_certification_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.certifications_skills
    ADD CONSTRAINT certifications_skills_certification_id_fkey FOREIGN KEY (certification_id) REFERENCES career.certifications(id) ON DELETE CASCADE;


--
-- Name: certifications_skills certifications_skills_skill_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.certifications_skills
    ADD CONSTRAINT certifications_skills_skill_id_fkey FOREIGN KEY (skill_id) REFERENCES career.skills(id) ON DELETE CASCADE;


--
-- Name: certifications_technologies certifications_technologies_certification_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.certifications_technologies
    ADD CONSTRAINT certifications_technologies_certification_id_fkey FOREIGN KEY (certification_id) REFERENCES career.certifications(id) ON DELETE CASCADE;


--
-- Name: certifications_technologies certifications_technologies_technology_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.certifications_technologies
    ADD CONSTRAINT certifications_technologies_technology_id_fkey FOREIGN KEY (technology_id) REFERENCES career.technologies(id) ON DELETE CASCADE;


--
-- Name: certifications certifications_user_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.certifications
    ADD CONSTRAINT certifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES career.users(id) ON DELETE CASCADE;


--
-- Name: educations_skills educations_skills_education_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.educations_skills
    ADD CONSTRAINT educations_skills_education_id_fkey FOREIGN KEY (education_id) REFERENCES career.educations(id) ON DELETE CASCADE;


--
-- Name: educations_skills educations_skills_skill_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.educations_skills
    ADD CONSTRAINT educations_skills_skill_id_fkey FOREIGN KEY (skill_id) REFERENCES career.skills(id) ON DELETE CASCADE;


--
-- Name: educations_technologies educations_technologies_education_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.educations_technologies
    ADD CONSTRAINT educations_technologies_education_id_fkey FOREIGN KEY (education_id) REFERENCES career.educations(id) ON DELETE CASCADE;


--
-- Name: educations_technologies educations_technologies_technology_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.educations_technologies
    ADD CONSTRAINT educations_technologies_technology_id_fkey FOREIGN KEY (technology_id) REFERENCES career.technologies(id) ON DELETE CASCADE;


--
-- Name: educations educations_user_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.educations
    ADD CONSTRAINT educations_user_id_fkey FOREIGN KEY (user_id) REFERENCES career.users(id) ON DELETE CASCADE;


--
-- Name: experiences_skills experiences_skills_experience_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.experiences_skills
    ADD CONSTRAINT experiences_skills_experience_id_fkey FOREIGN KEY (experience_id) REFERENCES career.experiences(id) ON DELETE CASCADE;


--
-- Name: experiences_skills experiences_skills_skill_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.experiences_skills
    ADD CONSTRAINT experiences_skills_skill_id_fkey FOREIGN KEY (skill_id) REFERENCES career.skills(id) ON DELETE CASCADE;


--
-- Name: experiences_technologies experiences_technologies_experience_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.experiences_technologies
    ADD CONSTRAINT experiences_technologies_experience_id_fkey FOREIGN KEY (experience_id) REFERENCES career.experiences(id) ON DELETE CASCADE;


--
-- Name: experiences_technologies experiences_technologies_technology_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.experiences_technologies
    ADD CONSTRAINT experiences_technologies_technology_id_fkey FOREIGN KEY (technology_id) REFERENCES career.technologies(id) ON DELETE CASCADE;


--
-- Name: experiences experiences_user_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.experiences
    ADD CONSTRAINT experiences_user_id_fkey FOREIGN KEY (user_id) REFERENCES career.users(id) ON DELETE CASCADE;


--
-- Name: languages languages_user_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.languages
    ADD CONSTRAINT languages_user_id_fkey FOREIGN KEY (user_id) REFERENCES career.users(id) ON DELETE CASCADE;


--
-- Name: master_career_paths master_career_paths_user_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.master_career_paths
    ADD CONSTRAINT master_career_paths_user_id_fkey FOREIGN KEY (user_id) REFERENCES career.users(id) ON DELETE CASCADE;


--
-- Name: master_paths_pillars master_paths_pillars_path_same_user_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.master_paths_pillars
    ADD CONSTRAINT master_paths_pillars_path_same_user_fkey FOREIGN KEY (master_career_path_id, user_id) REFERENCES career.master_career_paths(id, user_id) ON DELETE CASCADE;


--
-- Name: master_paths_pillars master_paths_pillars_pillar_same_user_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.master_paths_pillars
    ADD CONSTRAINT master_paths_pillars_pillar_same_user_fkey FOREIGN KEY (pillar_id, user_id) REFERENCES career.professional_pillars(id, user_id) ON DELETE CASCADE;


--
-- Name: pillars_projects pillars_projects_pillar_same_user_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_projects
    ADD CONSTRAINT pillars_projects_pillar_same_user_fkey FOREIGN KEY (pillar_id, user_id) REFERENCES career.professional_pillars(id, user_id) ON DELETE CASCADE;


--
-- Name: pillars_projects pillars_projects_project_same_user_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_projects
    ADD CONSTRAINT pillars_projects_project_same_user_fkey FOREIGN KEY (project_id, user_id) REFERENCES career.projects(id, user_id) ON DELETE CASCADE;


--
-- Name: pillars_skills pillars_skills_pillar_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_skills
    ADD CONSTRAINT pillars_skills_pillar_id_fkey FOREIGN KEY (pillar_id) REFERENCES career.professional_pillars(id) ON DELETE CASCADE;


--
-- Name: pillars_skills pillars_skills_skill_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_skills
    ADD CONSTRAINT pillars_skills_skill_id_fkey FOREIGN KEY (skill_id) REFERENCES career.skills(id) ON DELETE CASCADE;


--
-- Name: pillars_technologies pillars_technologies_pillar_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_technologies
    ADD CONSTRAINT pillars_technologies_pillar_id_fkey FOREIGN KEY (pillar_id) REFERENCES career.professional_pillars(id) ON DELETE CASCADE;


--
-- Name: pillars_technologies pillars_technologies_technology_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.pillars_technologies
    ADD CONSTRAINT pillars_technologies_technology_id_fkey FOREIGN KEY (technology_id) REFERENCES career.technologies(id) ON DELETE CASCADE;


--
-- Name: professional_pillars professional_pillars_user_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.professional_pillars
    ADD CONSTRAINT professional_pillars_user_id_fkey FOREIGN KEY (user_id) REFERENCES career.users(id) ON DELETE CASCADE;


--
-- Name: projects projects_parent_same_user_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects
    ADD CONSTRAINT projects_parent_same_user_fkey FOREIGN KEY (parent_id, user_id) REFERENCES career.projects(id, user_id) ON DELETE CASCADE;


--
-- Name: projects_skills projects_skills_project_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects_skills
    ADD CONSTRAINT projects_skills_project_id_fkey FOREIGN KEY (project_id) REFERENCES career.projects(id) ON DELETE CASCADE;


--
-- Name: projects_skills projects_skills_skill_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects_skills
    ADD CONSTRAINT projects_skills_skill_id_fkey FOREIGN KEY (skill_id) REFERENCES career.skills(id) ON DELETE CASCADE;


--
-- Name: projects_technologies projects_technologies_project_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects_technologies
    ADD CONSTRAINT projects_technologies_project_id_fkey FOREIGN KEY (project_id) REFERENCES career.projects(id) ON DELETE CASCADE;


--
-- Name: projects_technologies projects_technologies_technology_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects_technologies
    ADD CONSTRAINT projects_technologies_technology_id_fkey FOREIGN KEY (technology_id) REFERENCES career.technologies(id) ON DELETE CASCADE;


--
-- Name: projects projects_user_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.projects
    ADD CONSTRAINT projects_user_id_fkey FOREIGN KEY (user_id) REFERENCES career.users(id) ON DELETE CASCADE;


--
-- Name: publications publications_user_id_fkey; Type: FK CONSTRAINT; Schema: career; Owner: -
--

ALTER TABLE ONLY career.publications
    ADD CONSTRAINT publications_user_id_fkey FOREIGN KEY (user_id) REFERENCES career.users(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict careergraph

