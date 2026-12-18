-- =============================================================================
-- DATABASE MANAGEMENT SYSTEMS (DBMS) PROJECT — COMPLETE MASTER FILE
-- Project Title : JalSathi – Rainwater Harvesting & Groundwater Monitoring System
-- Student Name  : Rishita Sharma      | Roll No : 2510993023
-- Programme     : BE CSE (AI/ML)      | Semester: 3rd, Section AIML
-- Subject       : DBMS – 24CSE0209    | RDBMS   : MySQL 8.0+
-- Phases Covered: Phase 1 (ERD/Schema) | Phase 2 (DDL+DML+Views)
--                 Phase 3 (Normalization) | Phase 4 (Cursors / SP / Functions / Triggers)
-- =============================================================================

-- =============================================================================
-- SECTION 0 : CREATE DATABASE
-- =============================================================================
CREATE DATABASE IF NOT EXISTS jalsathi_db;

USE jalsathi_db;


-- =============================================================================
-- SECTION 1 : DROP EXISTING OBJECTS  (safe re-run)
-- =============================================================================

DROP TRIGGER   IF EXISTS trg_log_status_update;
DROP TRIGGER   IF EXISTS trg_auto_groundwater_alert;

DROP PROCEDURE IF EXISTS sp_get_building_info;
DROP PROCEDURE IF EXISTS sp_update_operational_status;
DROP PROCEDURE IF EXISTS proc_list_inspector_areas;
DROP PROCEDURE IF EXISTS proc_unit_water_summary;

DROP FUNCTION  IF EXISTS fn_full_name;
DROP FUNCTION  IF EXISTS fn_total_water_collected;
DROP FUNCTION  IF EXISTS fn_estimate_harvest_potential;

DROP VIEW IF EXISTS vw_water_record_derived;
DROP VIEW IF EXISTS vw_building_details;
DROP VIEW IF EXISTS vw_area_summary;
DROP VIEW IF EXISTS vw_inspector_assignments;

DROP TABLE IF EXISTS UNIT_AUDIT_LOG;
DROP TABLE IF EXISTS AREA_ASSIGNMENT;
DROP TABLE IF EXISTS ALERT;
DROP TABLE IF EXISTS GROUNDWATER_READING;
DROP TABLE IF EXISTS RAINFALL_RECORD;
DROP TABLE IF EXISTS WATER_RECORD;
DROP TABLE IF EXISTS HARVESTING_UNIT;
DROP TABLE IF EXISTS BUILDING;
DROP TABLE IF EXISTS INSPECTOR_CERTIFICATION;
DROP TABLE IF EXISTS FIELD_INSPECTOR;
DROP TABLE IF EXISTS USER_CONTACT;
DROP TABLE IF EXISTS USER;
DROP TABLE IF EXISTS AREA;


-- =============================================================================
-- SECTION 2 : DDL — TABLE CREATION  (Phase 1 & 2 Schema — BCNF Compliant)
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 1 : AREA
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE AREA (
    area_id   INT AUTO_INCREMENT,
    area_name VARCHAR(100) NOT NULL,
    district  VARCHAR(50)  NOT NULL,
    state     VARCHAR(50)  NOT NULL DEFAULT 'Punjab',
    pincode   CHAR(6)      NOT NULL,
    CONSTRAINT pk_area        PRIMARY KEY (area_id),
    CONSTRAINT chk_area_pin   CHECK (pincode REGEXP '^[0-9]{6}$')
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 2 : USER
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE USER (
    user_id          INT AUTO_INCREMENT,
    first_name       VARCHAR(50)  NOT NULL,
    last_name        VARCHAR(50)  NOT NULL,
    email_address    VARCHAR(100) NOT NULL UNIQUE,
    account_password VARCHAR(255) NOT NULL,
    user_role        VARCHAR(20)  NOT NULL,
    CONSTRAINT pk_user       PRIMARY KEY (user_id),
    CONSTRAINT chk_email     CHECK (email_address LIKE '%@%.%'),
    CONSTRAINT chk_user_role CHECK (user_role IN ('Resident','Inspector','Authority','Admin'))
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 3 : USER_CONTACT  (resolves multi-valued attribute on USER — 1NF)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE USER_CONTACT (
    user_id        INT         NOT NULL,
    contact_number VARCHAR(15) NOT NULL,
    CONSTRAINT pk_user_contact   PRIMARY KEY (user_id, contact_number),
    CONSTRAINT fk_uc_user        FOREIGN KEY (user_id)
        REFERENCES USER (user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_contact_num   CHECK (contact_number REGEXP '^[0-9]{10,15}$')
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 4 : FIELD_INSPECTOR
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE FIELD_INSPECTOR (
    inspector_id    INT AUTO_INCREMENT,
    user_id         INT          NOT NULL UNIQUE,
    badge_number    VARCHAR(30)  NOT NULL UNIQUE,
    department_name VARCHAR(100) NOT NULL DEFAULT 'Groundwater & Hydrology',
    CONSTRAINT pk_field_inspector PRIMARY KEY (inspector_id),
    CONSTRAINT fk_fi_user         FOREIGN KEY (user_id)
        REFERENCES USER (user_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 5 : INSPECTOR_CERTIFICATION  (resolves multi-valued attribute — 1NF)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE INSPECTOR_CERTIFICATION (
    inspector_id       INT          NOT NULL,
    certification_name VARCHAR(100) NOT NULL,
    CONSTRAINT pk_inspector_cert PRIMARY KEY (inspector_id, certification_name),
    CONSTRAINT fk_ic_inspector   FOREIGN KEY (inspector_id)
        REFERENCES FIELD_INSPECTOR (inspector_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 6 : BUILDING
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE BUILDING (
    building_id         INT AUTO_INCREMENT,
    user_id             INT           NOT NULL,
    area_id             INT           NOT NULL,
    street_name         VARCHAR(100)  NOT NULL,
    ward_number         VARCHAR(20)   NOT NULL,
    landmark            VARCHAR(100)  NULL,
    building_type       VARCHAR(20)   NOT NULL,
    roof_area_sq_meters DECIMAL(10,2) NOT NULL,
    occupant_count      INT           NOT NULL DEFAULT 1,
    CONSTRAINT pk_building         PRIMARY KEY (building_id),
    CONSTRAINT fk_b_user           FOREIGN KEY (user_id)
        REFERENCES USER (user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_b_area           FOREIGN KEY (area_id)
        REFERENCES AREA (area_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_b_type          CHECK (building_type IN ('Residential','Commercial','Institutional')),
    CONSTRAINT chk_b_roof          CHECK (roof_area_sq_meters > 0),
    CONSTRAINT chk_b_occupants     CHECK (occupant_count >= 1)
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 7 : HARVESTING_UNIT
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE HARVESTING_UNIT (
    unit_id            INT AUTO_INCREMENT,
    building_id        INT           NOT NULL,
    unit_type          VARCHAR(20)   NOT NULL,
    capacity_litres    DECIMAL(12,2) NOT NULL,
    installation_date  DATE          NOT NULL,
    operational_status VARCHAR(25)   NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_harvesting_unit  PRIMARY KEY (unit_id),
    CONSTRAINT fk_hu_building      FOREIGN KEY (building_id)
        REFERENCES BUILDING (building_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_hu_type         CHECK (unit_type IN ('Storage Tank','Recharge Pit')),
    CONSTRAINT chk_hu_capacity     CHECK (capacity_litres > 0),
    CONSTRAINT chk_hu_status       CHECK (operational_status IN ('Active','Under Maintenance','Inactive'))
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 8 : WATER_RECORD  (Weak Entity — depends on HARVESTING_UNIT)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE WATER_RECORD (
    unit_id                INT           NOT NULL,
    record_id              INT           NOT NULL,
    record_date            DATE          NOT NULL,
    water_collected_litres DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    water_used_litres      DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT pk_water_record    PRIMARY KEY (unit_id, record_id),
    CONSTRAINT fk_wr_unit         FOREIGN KEY (unit_id)
        REFERENCES HARVESTING_UNIT (unit_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_wr_collected   CHECK (water_collected_litres >= 0),
    CONSTRAINT chk_wr_used        CHECK (water_used_litres >= 0)
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 9 : RAINFALL_RECORD
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE RAINFALL_RECORD (
    rainfall_id        INT AUTO_INCREMENT,
    area_id            INT          NOT NULL,
    measurement_date   DATE         NOT NULL,
    rainfall_amount_mm DECIMAL(8,2) NOT NULL,
    data_source        VARCHAR(50)  NOT NULL DEFAULT 'Automated Gauge',
    CONSTRAINT pk_rainfall_record PRIMARY KEY (rainfall_id),
    CONSTRAINT fk_rr_area         FOREIGN KEY (area_id)
        REFERENCES AREA (area_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_rr_amount      CHECK (rainfall_amount_mm >= 0.0)
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 10 : GROUNDWATER_READING
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE GROUNDWATER_READING (
    reading_id   INT AUTO_INCREMENT,
    area_id      INT          NOT NULL,
    inspector_id INT          NOT NULL,
    reading_date DATE         NOT NULL,
    depth_meters DECIMAL(6,2) NOT NULL,
    CONSTRAINT pk_gw_reading   PRIMARY KEY (reading_id),
    CONSTRAINT fk_gw_area      FOREIGN KEY (area_id)
        REFERENCES AREA (area_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_gw_inspector FOREIGN KEY (inspector_id)
        REFERENCES FIELD_INSPECTOR (inspector_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_gw_depth    CHECK (depth_meters > 0.0)
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 11 : ALERT
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE ALERT (
    alert_id          INT AUTO_INCREMENT,
    area_id           INT         NOT NULL,
    alert_type        VARCHAR(30) NOT NULL,
    alert_message     TEXT        NOT NULL,
    generated_date    TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolution_status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    CONSTRAINT pk_alert        PRIMARY KEY (alert_id),
    CONSTRAINT fk_alert_area   FOREIGN KEY (area_id)
        REFERENCES AREA (area_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_alert_type  CHECK (alert_type IN ('Low Storage Warning','Critical Water Table Drop')),
    CONSTRAINT chk_alert_res   CHECK (resolution_status IN ('Pending','In Progress','Resolved'))
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 12 : AREA_ASSIGNMENT  (Associative / Junction table for M:N)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE AREA_ASSIGNMENT (
    assignment_id   INT AUTO_INCREMENT UNIQUE,
    inspector_id    INT         NOT NULL,
    area_id         INT         NOT NULL,
    assignment_date DATE        NOT NULL,
    shift_schedule  VARCHAR(20) NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_area_assignment  PRIMARY KEY (inspector_id, area_id, assignment_date),
    CONSTRAINT fk_aa_inspector     FOREIGN KEY (inspector_id)
        REFERENCES FIELD_INSPECTOR (inspector_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_aa_area          FOREIGN KEY (area_id)
        REFERENCES AREA (area_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_aa_shift        CHECK (shift_schedule IN ('Morning','Evening','Full-Day')),
    CONSTRAINT chk_aa_status       CHECK (status IN ('Active','Completed','Reassigned'))
) ENGINE=InnoDB;

-- ─────────────────────────────────────────────────────────────────────────────
-- TABLE 13 : UNIT_AUDIT_LOG  (Phase 4 — populated automatically by trigger)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE UNIT_AUDIT_LOG (
    log_id     INT AUTO_INCREMENT,
    unit_id    INT         NOT NULL,
    old_status VARCHAR(25) NULL,
    new_status VARCHAR(25) NOT NULL,
    changed_at TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_audit PRIMARY KEY (log_id)
) ENGINE=InnoDB;


-- =============================================================================
-- SECTION 3 : VIEWS — Derived Attributes  (Phase 2)
-- =============================================================================

CREATE OR REPLACE VIEW vw_area_summary AS
SELECT
    a.area_id,
    a.area_name,
    a.district,
    a.state,
    a.pincode,
    COUNT(b.building_id) AS total_buildings
FROM AREA a
LEFT JOIN BUILDING b ON a.area_id = b.area_id
GROUP BY a.area_id, a.area_name, a.district, a.state, a.pincode;

CREATE OR REPLACE VIEW vw_building_details AS
SELECT
    b.building_id,
    CONCAT(u.first_name, ' ', u.last_name)         AS property_owner,
    u.email_address                                AS owner_email,
    a.area_name,
    CONCAT(b.street_name, ', Ward ', b.ward_number) AS full_address,
    b.building_type,
    b.roof_area_sq_meters,
    b.occupant_count,
    ROUND(b.roof_area_sq_meters * 0.85 * 650, 2)   AS estimated_harvest_capacity_litres
FROM BUILDING b
JOIN USER u ON b.user_id = u.user_id
JOIN AREA a ON b.area_id = a.area_id;

CREATE OR REPLACE VIEW vw_water_record_derived AS
SELECT
    wr.unit_id,
    wr.record_id,
    hu.unit_type,
    wr.record_date,
    wr.water_collected_litres,
    wr.water_used_litres,
    (wr.water_collected_litres - wr.water_used_litres) AS net_daily_change_litres
FROM WATER_RECORD wr
JOIN HARVESTING_UNIT hu ON wr.unit_id = hu.unit_id;

CREATE OR REPLACE VIEW vw_inspector_assignments AS
SELECT
    aa.assignment_id,
    fi.badge_number,
    CONCAT(u.first_name, ' ', u.last_name) AS inspector_name,
    a.area_name,
    aa.assignment_date,
    aa.shift_schedule,
    aa.status
FROM AREA_ASSIGNMENT aa
JOIN FIELD_INSPECTOR fi ON aa.inspector_id = fi.inspector_id
JOIN USER u             ON fi.user_id      = u.user_id
JOIN AREA a             ON aa.area_id      = a.area_id;


-- =============================================================================
-- SECTION 4 : DML — SAMPLE DATA  (Phase 2)
-- =============================================================================

INSERT INTO AREA (area_id, area_name, district, state, pincode) VALUES
(1, 'Model Town Ward 12',       'Ludhiana',   'Punjab', '141002'),
(2, 'Urban Estate Phase 2',     'Jalandhar',  'Punjab', '144022'),
(3, 'Ranjit Avenue Sector B',   'Amritsar',   'Punjab', '143001'),
(4, 'Sector 17 Commercial Hub', 'Chandigarh', 'UT',     '160017');

INSERT INTO USER (user_id, first_name, last_name, email_address, account_password, user_role) VALUES
(1, 'Rishita',   'Sharma', 'rishita.admin@jalsathi.gov.in', 'hash_admin_9921', 'Admin'),
(2, 'Aarav',     'Patel',  'aarav.patel@jalsathi.gov.in',   'hash_insp_3321',  'Inspector'),
(3, 'Priya',     'Singh',  'priya.singh@jalsathi.gov.in',   'hash_insp_4455',  'Inspector'),
(4, 'Siddharth', 'Verma',  'sid.verma@gmail.com',           'hash_res_1102',   'Resident'),
(5, 'Meenakshi', 'Gupta',  'meenakshi.g@outlook.com',       'hash_res_8871',   'Resident'),
(6, 'Harpreet',  'Kaur',   'harpreet.k@yahoo.com',          'hash_res_9012',   'Resident');

INSERT INTO USER_CONTACT (user_id, contact_number) VALUES
(1,'9876543210'),(1,'9876543211'),
(2,'9123456789'),
(3,'9988776655'),
(4,'9417012345'),(4,'9417098765'),
(5,'9814054321'),
(6,'9780011223');

INSERT INTO FIELD_INSPECTOR (inspector_id, user_id, badge_number, department_name) VALUES
(1, 2, 'INS-2026-101', 'Hydro-Survey Wing'),
(2, 3, 'INS-2026-102', 'Groundwater Quality Cell');

INSERT INTO INSPECTOR_CERTIFICATION (inspector_id, certification_name) VALUES
(1, 'Certified Hydro-Surveyor Level 1'),
(1, 'Confined Space & Well Safety Officer'),
(2, 'Water Quality Analytics Specialist'),
(2, 'GIS Mapping & Borewell Auditor');

INSERT INTO BUILDING (building_id, user_id, area_id, street_name, ward_number, landmark,
                      building_type, roof_area_sq_meters, occupant_count) VALUES
(1, 4, 1, 'Grand Trunk Road',    'Ward 12', 'Near Central Park',           'Residential',  150.50,  4),
(2, 4, 1, 'Club Road Avenue',    'Ward 12', 'Opposite Sacred Heart School','Commercial',   450.00, 15),
(3, 5, 2, 'Main Boulevard',      'Ward 5',  'Behind Municipal Tank',       'Residential',  220.00,  5),
(4, 6, 3, 'Green Avenue Lane 3', 'Ward 8',  'Near GTB Hospital',           'Institutional',800.00, 50),
(5, 5, 4, 'Jan Marg Block C',    'Ward 1',  'Near Plaza Fountain',         'Commercial',   600.00, 30);

INSERT INTO HARVESTING_UNIT (unit_id, building_id, unit_type, capacity_litres,
                              installation_date, operational_status) VALUES
(1, 1, 'Storage Tank',  5000.00, '2024-05-10', 'Active'),
(2, 1, 'Recharge Pit', 10000.00, '2024-06-01', 'Inactive'),
(3, 2, 'Storage Tank', 15000.00, '2023-11-15', 'Active'),
(4, 3, 'Storage Tank',  8000.00, '2025-01-20', 'Under Maintenance'),
(5, 4, 'Recharge Pit', 25000.00, '2023-08-05', 'Active'),
(6, 5, 'Storage Tank', 12000.00, '2024-09-12', 'Active');

INSERT INTO WATER_RECORD (unit_id, record_id, record_date,
                          water_collected_litres, water_used_litres) VALUES
(1,1,'2026-10-01', 450.00,180.00),
(1,2,'2026-10-02', 300.00,210.00),
(1,3,'2026-10-03',   0.00,190.00),
(3,1,'2026-10-01',1200.00,600.00),
(3,2,'2026-10-02', 850.00,720.00),
(4,1,'2026-10-01',   0.00,  0.00),
(6,1,'2026-10-01',1500.00,950.00);

INSERT INTO RAINFALL_RECORD (rainfall_id, area_id, measurement_date,
                              rainfall_amount_mm, data_source) VALUES
(1,1,'2026-10-01',42.50,'IMD Automated Weather Station'),
(2,1,'2026-10-02',18.00,'IMD Automated Weather Station'),
(3,2,'2026-10-01',35.00,'District Met Office'),
(4,3,'2026-10-01',50.20,'Municipal Rain Sensor'),
(5,4,'2026-10-01',28.40,'UT Hydro Telemetry');

INSERT INTO GROUNDWATER_READING (reading_id, area_id, inspector_id,
                                  reading_date, depth_meters) VALUES
(1,1,1,'2026-10-01',14.20),
(2,2,2,'2026-10-01',18.50),
(3,3,2,'2026-10-02',21.80),
(4,4,1,'2026-10-02',11.60);

INSERT INTO ALERT (alert_id, area_id, alert_type, alert_message,
                   generated_date, resolution_status) VALUES
(1,1,'Low Storage Warning',
 'Water reserve level dropped below 20% in Ward 12 residential cluster.',
 '2026-10-03 09:30:00','In Progress');

INSERT INTO AREA_ASSIGNMENT (assignment_id, inspector_id, area_id,
                              assignment_date, shift_schedule, status) VALUES
(1,1,1,'2026-10-01','Morning', 'Completed'),
(2,1,4,'2026-10-02','Evening', 'Active'),
(3,2,2,'2026-10-01','Morning', 'Completed'),
(4,2,3,'2026-10-02','Full-Day','Active');


-- =============================================================================
-- SECTION 5 : CURSORS (2 Programs inside Stored Procedures) — Phase 4
-- =============================================================================

DELIMITER //

-- ─────────────────────────────────────────────────────────────────────────────
-- CURSOR PROGRAM 1 : proc_list_inspector_areas
-- Input  : p_status_filter VARCHAR(20) — 'Active', 'Completed', 'Reassigned', or 'ALL'
-- Purpose: Iterates row-by-row over inspector assignments using DECLARE, OPEN,
--          FETCH, CLOSE, CONTINUE HANDLER FOR NOT FOUND, and EXIT HANDLER.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE PROCEDURE proc_list_inspector_areas(IN p_status_filter VARCHAR(20))
BEGIN
    DECLARE v_done        INT          DEFAULT FALSE;
    DECLARE v_cursor_open BOOLEAN      DEFAULT FALSE;
    DECLARE v_row_count   INT          DEFAULT 0;
    DECLARE v_badge       VARCHAR(30);
    DECLARE v_name        VARCHAR(105);
    DECLARE v_dept        VARCHAR(100);
    DECLARE v_area        VARCHAR(100);
    DECLARE v_date        DATE;
    DECLARE v_shift       VARCHAR(20);
    DECLARE v_status      VARCHAR(20);
    DECLARE v_shift_hours INT;
    DECLARE v_err_msg     VARCHAR(255);

    DECLARE cur_assign CURSOR FOR
        SELECT fi.badge_number,
               CONCAT(u.first_name, ' ', u.last_name),
               fi.department_name,
               a.area_name,
               aa.assignment_date,
               aa.shift_schedule,
               aa.status
        FROM AREA_ASSIGNMENT aa
        JOIN FIELD_INSPECTOR fi ON aa.inspector_id = fi.inspector_id
        JOIN USER u             ON fi.user_id      = u.user_id
        JOIN AREA a             ON aa.area_id      = a.area_id
        WHERE (p_status_filter = 'ALL' OR aa.status = p_status_filter)
        ORDER BY fi.badge_number, aa.assignment_date;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        IF v_cursor_open THEN
            CLOSE cur_assign;
            SET v_cursor_open = FALSE;
        END IF;
        DROP TEMPORARY TABLE IF EXISTS tmp_inspector_areas;
        SELECT CONCAT('Cursor Error: ', v_err_msg) AS message;
    END;

    IF p_status_filter IS NULL
       OR p_status_filter NOT IN ('Active', 'Completed', 'Reassigned', 'ALL') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid filter. Allowed values: Active, Completed, Reassigned, ALL.';
    END IF;

    DROP TEMPORARY TABLE IF EXISTS tmp_inspector_areas;
    CREATE TEMPORARY TABLE tmp_inspector_areas (
        badge_number   VARCHAR(30),
        inspector_name VARCHAR(105),
        department     VARCHAR(100),
        area_name      VARCHAR(100),
        assign_date    DATE,
        shift_schedule VARCHAR(20),
        shift_hours    INT,
        status         VARCHAR(20)
    );

    OPEN cur_assign;
    SET v_cursor_open = TRUE;

    fetch_loop: LOOP
        FETCH cur_assign INTO v_badge, v_name, v_dept, v_area, v_date, v_shift, v_status;
        IF v_done THEN
            LEAVE fetch_loop;
        END IF;

        -- Row-level processing: compute shift workload hours
        IF v_shift = 'Full-Day' THEN
            SET v_shift_hours = 8;
        ELSE
            SET v_shift_hours = 4;
        END IF;

        SET v_row_count = v_row_count + 1;
        INSERT INTO tmp_inspector_areas
        VALUES (v_badge, v_name, v_dept, v_area, v_date, v_shift, v_shift_hours, v_status);
    END LOOP;

    CLOSE cur_assign;
    SET v_cursor_open = FALSE;

    IF v_row_count = 0 THEN
        SELECT CONCAT('No assignments found matching filter: ', p_status_filter) AS message;
    ELSE
        SELECT * FROM tmp_inspector_areas;
    END IF;

    DROP TEMPORARY TABLE IF EXISTS tmp_inspector_areas;
END//


-- ─────────────────────────────────────────────────────────────────────────────
-- CURSOR PROGRAM 2 : proc_unit_water_summary
-- Purpose: Iterates through every harvesting unit row-by-row using a cursor,
--          computes net balance, capacity utilization %, performance category,
--          and accumulates grand totals across all units.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE PROCEDURE proc_unit_water_summary()
BEGIN
    DECLARE v_done            INT           DEFAULT FALSE;
    DECLARE v_cursor_open     BOOLEAN       DEFAULT FALSE;
    DECLARE v_unit_id         INT;
    DECLARE v_unit_type       VARCHAR(20);
    DECLARE v_capacity        DECIMAL(12,2);
    DECLARE v_collected       DECIMAL(12,2);
    DECLARE v_used            DECIMAL(12,2);
    DECLARE v_net_balance     DECIMAL(12,2);
    DECLARE v_util_pct        DECIMAL(6,2);
    DECLARE v_category        VARCHAR(20);
    DECLARE v_grand_collected DECIMAL(14,2) DEFAULT 0.00;
    DECLARE v_grand_used      DECIMAL(14,2) DEFAULT 0.00;
    DECLARE v_units_processed INT           DEFAULT 0;
    DECLARE v_err_msg         VARCHAR(255);

    DECLARE cur_units CURSOR FOR
        SELECT hu.unit_id,
               hu.unit_type,
               hu.capacity_litres,
               COALESCE(SUM(wr.water_collected_litres), 0.00),
               COALESCE(SUM(wr.water_used_litres), 0.00)
        FROM HARVESTING_UNIT hu
        LEFT JOIN WATER_RECORD wr ON hu.unit_id = wr.unit_id
        GROUP BY hu.unit_id, hu.unit_type, hu.capacity_litres
        ORDER BY hu.unit_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        IF v_cursor_open THEN
            CLOSE cur_units;
            SET v_cursor_open = FALSE;
        END IF;
        DROP TEMPORARY TABLE IF EXISTS tmp_water_summary;
        SELECT CONCAT('Cursor Error: ', v_err_msg) AS message;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_water_summary;
    CREATE TEMPORARY TABLE tmp_water_summary (
        unit_id            INT,
        unit_type          VARCHAR(20),
        capacity_L         DECIMAL(12,2),
        total_collected_L  DECIMAL(12,2),
        total_used_L       DECIMAL(12,2),
        net_balance_L      DECIMAL(12,2),
        utilization_pct    DECIMAL(6,2),
        balance_status     VARCHAR(20)
    );

    OPEN cur_units;
    SET v_cursor_open = TRUE;

    fetch_loop: LOOP
        FETCH cur_units INTO v_unit_id, v_unit_type, v_capacity, v_collected, v_used;
        IF v_done THEN
            LEAVE fetch_loop;
        END IF;

        SET v_net_balance = v_collected - v_used;

        IF v_capacity > 0 THEN
            SET v_util_pct = ROUND((v_collected / v_capacity) * 100, 2);
        ELSE
            SET v_util_pct = 0.00;
        END IF;

        IF v_net_balance > 0 THEN
            SET v_category = 'Surplus';
        ELSEIF v_net_balance = 0 THEN
            SET v_category = 'Balanced / No Logs';
        ELSE
            SET v_category = 'Deficit';
        END IF;

        SET v_grand_collected = v_grand_collected + v_collected;
        SET v_grand_used      = v_grand_used + v_used;
        SET v_units_processed = v_units_processed + 1;

        INSERT INTO tmp_water_summary
        VALUES (v_unit_id, v_unit_type, v_capacity, v_collected,
                v_used, v_net_balance, v_util_pct, v_category);
    END LOOP;

    CLOSE cur_units;
    SET v_cursor_open = FALSE;

    SELECT * FROM tmp_water_summary ORDER BY unit_id;
    SELECT v_units_processed AS units_processed,
           v_grand_collected AS total_system_collected_L,
           v_grand_used      AS total_system_used_L,
           (v_grand_collected - v_grand_used) AS system_net_balance_L;

    DROP TEMPORARY TABLE IF EXISTS tmp_water_summary;
END//

DELIMITER ;


-- =============================================================================
-- SECTION 6 : STORED PROCEDURES (2 Programs) — Phase 4
-- =============================================================================

DELIMITER //

-- ─────────────────────────────────────────────────────────────────────────────
-- STORED PROCEDURE 1 : sp_get_building_info
-- Parameters: IN  p_user_id        INT
--             OUT p_building_count INT
-- ─────────────────────────────────────────────────────────────────────────────
CREATE PROCEDURE sp_get_building_info(
    IN  p_user_id        INT,
    OUT p_building_count INT
)
BEGIN
    DECLARE v_err_msg VARCHAR(255);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        SET p_building_count = -1;
        SELECT CONCAT('Error: ', v_err_msg) AS message;
    END;

    IF p_user_id IS NULL OR p_user_id <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid User ID. Must be a positive integer.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM USER WHERE user_id = p_user_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'User ID does not exist in JalSathi registry.';
    END IF;

    -- Statement 1: Populate OUT parameter with total buildings owned by user
    SELECT COUNT(*)
      INTO p_building_count
      FROM BUILDING
     WHERE user_id = p_user_id;

    -- Statement 2: Return building details joined with area and harvesting unit count
    SELECT
        b.building_id,
        CONCAT(u.first_name, ' ', u.last_name) AS owner_name,
        b.street_name,
        b.ward_number,
        b.building_type,
        b.roof_area_sq_meters,
        b.occupant_count,
        a.area_name,
        COUNT(hu.unit_id) AS installed_units
    FROM BUILDING b
    JOIN USER u                  ON b.user_id     = u.user_id
    JOIN AREA a                  ON b.area_id     = a.area_id
    LEFT JOIN HARVESTING_UNIT hu ON b.building_id = hu.building_id
    WHERE b.user_id = p_user_id
    GROUP BY b.building_id, u.first_name, u.last_name, b.street_name,
             b.ward_number, b.building_type, b.roof_area_sq_meters,
             b.occupant_count, a.area_name;
END//


-- ─────────────────────────────────────────────────────────────────────────────
-- STORED PROCEDURE 2 : sp_update_operational_status
-- Parameters: IN  p_unit_id         INT
--             IN  p_new_status      VARCHAR(25)
--             OUT p_previous_status VARCHAR(25)
--             OUT p_status_message  VARCHAR(255)
-- ─────────────────────────────────────────────────────────────────────────────
CREATE PROCEDURE sp_update_operational_status(
    IN  p_unit_id         INT,
    IN  p_new_status      VARCHAR(25),
    OUT p_previous_status VARCHAR(25),
    OUT p_status_message  VARCHAR(255)
)
BEGIN
    DECLARE v_err_msg VARCHAR(255);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_previous_status = NULL;
        SET p_status_message  = CONCAT('Transaction Rolled Back — ', v_err_msg);
        SELECT p_status_message AS message;
    END;

    START TRANSACTION;

        IF p_unit_id IS NULL OR p_unit_id <= 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Invalid Unit ID. Must be a positive integer.';
        END IF;

        IF p_new_status NOT IN ('Active', 'Under Maintenance', 'Inactive') THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Invalid status value. Allowed: Active, Under Maintenance, Inactive.';
        END IF;

        IF NOT EXISTS (SELECT 1 FROM HARVESTING_UNIT WHERE unit_id = p_unit_id) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Harvesting Unit does not exist.';
        END IF;

        SELECT operational_status
          INTO p_previous_status
          FROM HARVESTING_UNIT
         WHERE unit_id = p_unit_id;

        IF p_previous_status = p_new_status THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Unit is already in the requested operational status.';
        END IF;

        UPDATE HARVESTING_UNIT
           SET operational_status = p_new_status
         WHERE unit_id = p_unit_id;

    COMMIT;

    SET p_status_message = CONCAT('Unit ', p_unit_id, ' updated from ',
                                  p_previous_status, ' to ', p_new_status, '.');
    SELECT p_status_message AS message;
END//

DELIMITER ;


-- =============================================================================
-- SECTION 7 : USER-DEFINED FUNCTIONS (2 Programs) — Phase 4
-- =============================================================================

DELIMITER //

-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION 1 : fn_total_water_collected
-- Input  : p_unit_id INT
-- Returns: DECIMAL(12,2) — total water collected in litres;
--                          0.00 if unit exists with no logs;
--                         -1.00 if unit_id is invalid, missing, or SQL error
-- ─────────────────────────────────────────────────────────────────────────────
CREATE FUNCTION fn_total_water_collected(p_unit_id INT)
RETURNS DECIMAL(12,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total     DECIMAL(12,2) DEFAULT 0.00;
    DECLARE v_exists    INT           DEFAULT 0;
    DECLARE v_not_found BOOLEAN       DEFAULT FALSE;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_not_found = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        RETURN -1.00;
    END;

    IF p_unit_id IS NULL OR p_unit_id <= 0 THEN
        RETURN -1.00;
    END IF;

    SELECT unit_id
      INTO v_exists
      FROM HARVESTING_UNIT
     WHERE unit_id = p_unit_id
     LIMIT 1;

    IF v_not_found THEN
        RETURN -1.00;
    END IF;

    SELECT COALESCE(SUM(water_collected_litres), 0.00)
      INTO v_total
      FROM WATER_RECORD
     WHERE unit_id = p_unit_id;

    RETURN v_total;
END//


-- ─────────────────────────────────────────────────────────────────────────────
-- FUNCTION 2 : fn_estimate_harvest_potential
-- Input  : p_building_id INT, p_rainfall_mm DECIMAL(8,2)
-- Formula: roof_area_sq_meters * p_rainfall_mm * 0.85  (85% runoff efficiency)
-- Returns: DECIMAL(12,2) — estimated litres harvestable;
--                         -1.00 on invalid input, missing building, or SQL error
-- ─────────────────────────────────────────────────────────────────────────────
CREATE FUNCTION fn_estimate_harvest_potential(
    p_building_id INT,
    p_rainfall_mm DECIMAL(8,2)
)
RETURNS DECIMAL(12,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_roof_area DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_not_found BOOLEAN       DEFAULT FALSE;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_not_found = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        RETURN -1.00;
    END;

    IF p_building_id IS NULL OR p_building_id <= 0
       OR p_rainfall_mm IS NULL OR p_rainfall_mm < 0.00 THEN
        RETURN -1.00;
    END IF;

    SELECT roof_area_sq_meters
      INTO v_roof_area
      FROM BUILDING
     WHERE building_id = p_building_id
     LIMIT 1;

    IF v_not_found OR v_roof_area IS NULL THEN
        RETURN -1.00;
    END IF;

    RETURN ROUND(v_roof_area * p_rainfall_mm * 0.85, 2);
END//

DELIMITER ;


-- =============================================================================
-- SECTION 8 : TRIGGERS (2 Programs) — Phase 4
-- =============================================================================

DELIMITER //

-- ─────────────────────────────────────────────────────────────────────────────
-- TRIGGER 1 : trg_auto_groundwater_alert
-- Table : GROUNDWATER_READING   Event : AFTER INSERT
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TRIGGER trg_auto_groundwater_alert
AFTER INSERT ON GROUNDWATER_READING
FOR EACH ROW
BEGIN
    IF NEW.reading_date > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Trigger Error: Groundwater reading date cannot be in the future.';
    END IF;

    IF NEW.depth_meters > 300.00 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Trigger Error: Depth exceeds realistic aquifer limit (300.00m).';
    END IF;

    IF NEW.depth_meters >= 20.00 THEN
        INSERT INTO ALERT (area_id, alert_type, alert_message, resolution_status)
        VALUES (
            NEW.area_id,
            'Critical Water Table Drop',
            CONCAT('Critical depth: ', NEW.depth_meters,
                   'm on ', NEW.reading_date,
                   ' by Inspector ID ', NEW.inspector_id),
            'Pending'
        );
    END IF;
END//


-- ─────────────────────────────────────────────────────────────────────────────
-- TRIGGER 2 : trg_log_status_update
-- Table : HARVESTING_UNIT   Event : AFTER UPDATE
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TRIGGER trg_log_status_update
AFTER UPDATE ON HARVESTING_UNIT
FOR EACH ROW
BEGIN
    IF OLD.operational_status = 'Inactive' AND NEW.operational_status = 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Trigger Error: Inactive unit must undergo Under Maintenance before becoming Active.';
    END IF;

    IF NEW.capacity_litres <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Trigger Error: Harvesting unit capacity must be greater than zero.';
    END IF;

    IF OLD.operational_status <> NEW.operational_status THEN
        INSERT INTO UNIT_AUDIT_LOG (unit_id, old_status, new_status)
        VALUES (NEW.unit_id, OLD.operational_status, NEW.operational_status);
    END IF;
END//

DELIMITER ;


-- =============================================================================
-- SECTION 9 : TEST CALLS — verify all Phase 4 objects
-- =============================================================================

-- 1. Cursor Procedures
CALL proc_list_inspector_areas('ALL');
CALL proc_list_inspector_areas('Active');
CALL proc_list_inspector_areas('InvalidFilter');
CALL proc_unit_water_summary();

-- 2. Stored Procedures (IN & OUT params + Exception Handling)
CALL sp_get_building_info(4, @bldg_count);
SELECT @bldg_count AS total_buildings_for_user_4;
CALL sp_get_building_info(99, @bldg_count);
SELECT @bldg_count AS count_on_error;

CALL sp_update_operational_status(4, 'Active', @prev_status, @status_msg);
SELECT @prev_status AS previous_status, @status_msg AS outcome;
CALL sp_update_operational_status(4, 'Sleeping', @prev_status, @status_msg);

-- 3. User-Defined Functions
SELECT fn_total_water_collected(1)  AS unit_1_collected_litres;
SELECT fn_total_water_collected(5)  AS unit_5_collected_litres;
SELECT fn_total_water_collected(99) AS nonexistent_unit_result;

SELECT building_id,
       roof_area_sq_meters,
       fn_estimate_harvest_potential(building_id, 42.50) AS harvest_potential_42_5mm_L
  FROM BUILDING;
SELECT fn_estimate_harvest_potential(1, -10.00) AS invalid_rainfall_result;

-- 4. Triggers (Automation + SIGNAL SQLSTATE Validation)
-- Trigger 1 valid critical reading (>= 20m) -> auto ALERT
INSERT INTO GROUNDWATER_READING (area_id, inspector_id, reading_date, depth_meters)
VALUES (2, 1, '2026-11-01', 22.50);
SELECT * FROM ALERT WHERE alert_type = 'Critical Water Table Drop';

-- Trigger 2 valid update -> auto UNIT_AUDIT_LOG entry
CALL sp_update_operational_status(1, 'Under Maintenance', @prev_status, @status_msg);
SELECT * FROM UNIT_AUDIT_LOG;

-- =============================================================================
-- END OF JALSATHI COMPLETE PROJECT SQL FILE
-- =============================================================================
