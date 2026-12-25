-- seed_schema.sql: cấu trúc bảng mẫu (sinh bởi make_seed.py — đừng sửa tay)
--
-- PostgreSQL database dump
--


-- Dumped from database version 18.0
-- Dumped by pg_dump version 18.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: agv_map_benziers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.agv_map_benziers (
    id integer NOT NULL,
    map_id text,
    name character varying(255),
    id_source character varying(50),
    id_dest character varying(50),
    point_start_x double precision,
    point_start_y double precision,
    point_end_x double precision,
    point_end_y double precision,
    curve_point_start_x double precision,
    curve_point_start_y double precision,
    curve_point_end_x double precision,
    curve_point_end_y double precision,
    width double precision DEFAULT 0.3,
    speed double precision DEFAULT 0.3,
    move_direction integer DEFAULT 0,
    lidar_off boolean DEFAULT false,
    lidar_off_dir text DEFAULT 'none'::text,
    speed_bwd double precision,
    distance double precision,
    distance_manual boolean DEFAULT false,
    type_directions text,
    floor_id text DEFAULT ''::text
);


--
-- Name: agv_map_benziers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.agv_map_benziers_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: agv_map_benziers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.agv_map_benziers_id_seq OWNED BY public.agv_map_benziers.id;


--
-- Name: agv_map_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.agv_map_codes (
    id integer NOT NULL,
    map_id text,
    code_id integer NOT NULL,
    code text NOT NULL,
    x double precision NOT NULL,
    y double precision NOT NULL,
    theta double precision NOT NULL
);


--
-- Name: agv_map_codes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.agv_map_codes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: agv_map_codes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.agv_map_codes_id_seq OWNED BY public.agv_map_codes.id;


--
-- Name: agv_map_points; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.agv_map_points (
    id integer NOT NULL,
    map_id text,
    name_id text NOT NULL,
    name text,
    x double precision NOT NULL,
    y double precision NOT NULL,
    theta double precision NOT NULL,
    type integer DEFAULT 0,
    zone text,
    action jsonb,
    carrier integer DEFAULT 0,
    available boolean DEFAULT false,
    accuracy integer DEFAULT 0,
    speed double precision DEFAULT 0.5,
    floor_id text DEFAULT ''::text
);


--
-- Name: agv_map_points_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.agv_map_points_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: agv_map_points_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.agv_map_points_id_seq OWNED BY public.agv_map_points.id;


--
-- Name: agv_map_roads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.agv_map_roads (
    id integer NOT NULL,
    map_id text,
    name text,
    id_source text NOT NULL,
    id_dest text NOT NULL,
    point_start_x double precision NOT NULL,
    point_start_y double precision NOT NULL,
    point_end_x double precision NOT NULL,
    point_end_y double precision NOT NULL,
    width double precision DEFAULT 0.95,
    speed double precision DEFAULT 0.3,
    move_direction integer DEFAULT 0,
    distance double precision,
    lidar_off boolean DEFAULT false,
    lidar_off_dir text DEFAULT 'none'::text,
    speed_bwd double precision,
    distance_manual boolean DEFAULT false,
    type_directions text,
    floor_id text DEFAULT ''::text
);


--
-- Name: agv_map_roads_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.agv_map_roads_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: agv_map_roads_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.agv_map_roads_id_seq OWNED BY public.agv_map_roads.id;


--
-- Name: agv_maps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.agv_maps (
    id text NOT NULL,
    name text NOT NULL,
    origin_x double precision DEFAULT 0 NOT NULL,
    origin_y double precision DEFAULT 0 NOT NULL,
    origin_theta double precision DEFAULT 0 NOT NULL,
    resolution double precision DEFAULT 0.05 NOT NULL,
    image_path text,
    modify_time timestamp with time zone,
    layer integer DEFAULT 0,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    floors jsonb,
    elevators jsonb,
    zones jsonb
);


--
-- Name: agv_workflow_templates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.agv_workflow_templates (
    id integer NOT NULL,
    template_id character varying(36) DEFAULT (gen_random_uuid())::text,
    name character varying(200) NOT NULL,
    steps jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: agv_workflow_templates_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.agv_workflow_templates_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: agv_workflow_templates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.agv_workflow_templates_id_seq OWNED BY public.agv_workflow_templates.id;


--
-- Name: agv_map_benziers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_benziers ALTER COLUMN id SET DEFAULT nextval('public.agv_map_benziers_id_seq'::regclass);


--
-- Name: agv_map_codes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_codes ALTER COLUMN id SET DEFAULT nextval('public.agv_map_codes_id_seq'::regclass);


--
-- Name: agv_map_points id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_points ALTER COLUMN id SET DEFAULT nextval('public.agv_map_points_id_seq'::regclass);


--
-- Name: agv_map_roads id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_roads ALTER COLUMN id SET DEFAULT nextval('public.agv_map_roads_id_seq'::regclass);


--
-- Name: agv_workflow_templates id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_workflow_templates ALTER COLUMN id SET DEFAULT nextval('public.agv_workflow_templates_id_seq'::regclass);


--
-- Name: agv_map_benziers agv_map_benziers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_benziers
    ADD CONSTRAINT agv_map_benziers_pkey PRIMARY KEY (id);


--
-- Name: agv_map_codes agv_map_codes_map_id_code_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_codes
    ADD CONSTRAINT agv_map_codes_map_id_code_id_key UNIQUE (map_id, code_id);


--
-- Name: agv_map_codes agv_map_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_codes
    ADD CONSTRAINT agv_map_codes_pkey PRIMARY KEY (id);


--
-- Name: agv_map_points agv_map_points_map_id_name_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_points
    ADD CONSTRAINT agv_map_points_map_id_name_id_key UNIQUE (map_id, name_id);


--
-- Name: agv_map_points agv_map_points_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_points
    ADD CONSTRAINT agv_map_points_pkey PRIMARY KEY (id);


--
-- Name: agv_map_roads agv_map_roads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_roads
    ADD CONSTRAINT agv_map_roads_pkey PRIMARY KEY (id);


--
-- Name: agv_maps agv_maps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_maps
    ADD CONSTRAINT agv_maps_pkey PRIMARY KEY (id);


--
-- Name: agv_workflow_templates agv_workflow_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_workflow_templates
    ADD CONSTRAINT agv_workflow_templates_pkey PRIMARY KEY (id);


--
-- Name: agv_workflow_templates agv_workflow_templates_template_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_workflow_templates
    ADD CONSTRAINT agv_workflow_templates_template_id_key UNIQUE (template_id);


--
-- Name: idx_codes_map; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_codes_map ON public.agv_map_codes USING btree (map_id);


--
-- Name: idx_map_points_team; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_map_points_team ON public.agv_map_points USING btree (((action ->> 'team'::text))) WHERE ((action ->> 'locationType'::text) = 'DROPOFF'::text);


--
-- Name: idx_points_map; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_points_map ON public.agv_map_points USING btree (map_id);


--
-- Name: idx_roads_map; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_roads_map ON public.agv_map_roads USING btree (map_id);


--
-- Name: agv_map_benziers agv_map_benziers_map_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_benziers
    ADD CONSTRAINT agv_map_benziers_map_id_fkey FOREIGN KEY (map_id) REFERENCES public.agv_maps(id) ON DELETE CASCADE;


--
-- Name: agv_map_codes agv_map_codes_map_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_codes
    ADD CONSTRAINT agv_map_codes_map_id_fkey FOREIGN KEY (map_id) REFERENCES public.agv_maps(id) ON DELETE CASCADE;


--
-- Name: agv_map_points agv_map_points_map_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_points
    ADD CONSTRAINT agv_map_points_map_id_fkey FOREIGN KEY (map_id) REFERENCES public.agv_maps(id) ON DELETE CASCADE;


--
-- Name: agv_map_roads agv_map_roads_map_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agv_map_roads
    ADD CONSTRAINT agv_map_roads_map_id_fkey FOREIGN KEY (map_id) REFERENCES public.agv_maps(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--


