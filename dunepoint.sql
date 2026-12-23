-- =====================================================================
--  DunePoint Property Rental Management System (Dubai)
--  DBMS : MySQL / MariaDB
--  All names, emails and numbers are invented.
-- =====================================================================
--
--  BUSINESS RULES (each one is enforced by a constraint or a trigger)
--  ---------------------------------------------------------------
--  BR1  An owner may own many properties; each property is owned by
--       exactly one owner.                         -> FK properties.owner_id
--  BR2  An agent may manage many properties; each property is managed
--       by exactly one agent.                      -> FK properties.agent_id
--  BR3  A tenant may sign many leases; each lease is signed by exactly
--       one tenant.                                -> FK leases.tenant_id
--  BR4  A property may have many leases over time; each lease is for
--       exactly one property.                      -> FK leases.property_id
--  BR5  Each lease is arranged by exactly one agent.  -> FK leases.agent_id
--  BR6  A lease may have many rent payments; each payment belongs to
--       exactly one lease.                         -> FK rent_payments.lease_id
--  BR7  A property may have many maintenance requests; each request is
--       for exactly one property and may be reported by a tenant.
--                                                  -> FK maintenance_requests
--  BR8  Agents, owners and tenants must each have a unique, valid email.
--                                                  -> UNIQUE + CHECK
--  BR9  Agent and tenant phone numbers must be UAE numbers (+971).
--                                                  -> CHECK
--  BR10 Each agent has a unique Broker Registration Number (BRN) and a
--       commission rate between 0% and 5%.         -> UNIQUE + CHECK
--  BR11 Property type must be Apartment, Studio, Villa, Townhouse or
--       Penthouse; bedrooms 0-10; size and rent greater than 0.
--                                                  -> CHECK
--  BR12 A property is Available, Occupied or Under Maintenance and is
--       Available by default.                      -> CHECK + DEFAULT
--  BR13 A lease must end after it starts, rent must be greater than 0,
--       and rent is paid in 1, 2, 4, 6 or 12 cheques.  -> CHECK
--  BR14 The security deposit cannot be more than 10% of the annual rent.
--                                                  -> CHECK
--  BR15 Payment amount must be greater than 0; method is Cheque, Bank
--       Transfer, Card or Cash; a cheque payment must have a cheque
--       number.                                    -> CHECK
--  BR16 Maintenance priority is Low, Medium or High and the cost cannot
--       be negative.                               -> CHECK
--  BR17 A tenant must be at least 18 years old.   -> TRIGGER
--  BR18 A property cannot have two active leases at the same time, and a
--       property under maintenance cannot be leased.   -> TRIGGER
--  BR19 When an active lease is created the property becomes Occupied;
--       when it expires or is terminated the property becomes Available
--       again.                                     -> TRIGGER
--  BR20 Every new lease and every lease status change is recorded in an
--       audit table.                               -> TRIGGER + lease_audit
--  BR21 No payment can be recorded for a terminated lease.  -> TRIGGER
-- =====================================================================


-- =====================================================================
--  DATABASE IMPLEMENTATION
-- =====================================================================

-- Create the database (character set + collation constraints)
DROP DATABASE IF EXISTS property_rental_db;
CREATE DATABASE property_rental_db
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE property_rental_db;


-- Create the tables with constraints
-- PK, FK and other constraints are defined inside each table

-- Table 1: agents
CREATE TABLE agents (
    agent_id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    first_name       VARCHAR(50)  NOT NULL,
    last_name        VARCHAR(50)  NOT NULL,
    email            VARCHAR(100) NOT NULL UNIQUE,
    phone_number     VARCHAR(15)  NOT NULL,
    brn_number       VARCHAR(10)  NOT NULL UNIQUE,
    hire_date        DATE         NOT NULL,
    commission_rate  DECIMAL(4,2) NOT NULL DEFAULT 2.00,
    PRIMARY KEY (agent_id),
    CONSTRAINT chk_agents_email      CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT chk_agents_phone      CHECK (phone_number LIKE '+971%'),
    CONSTRAINT chk_agents_commission CHECK (commission_rate BETWEEN 0 AND 5)
) ENGINE=InnoDB;

-- Table 2: owners
CREATE TABLE owners (
    owner_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    first_name    VARCHAR(50)  NOT NULL,
    last_name     VARCHAR(50)  NOT NULL,
    email         VARCHAR(100) NOT NULL UNIQUE,
    phone_number  VARCHAR(15)  NOT NULL,
    nationality   VARCHAR(50),
    PRIMARY KEY (owner_id),
    CONSTRAINT chk_owners_email CHECK (email LIKE '%_@_%._%')
) ENGINE=InnoDB;

-- Table 3: properties
CREATE TABLE properties (
    property_id      INT UNSIGNED      NOT NULL AUTO_INCREMENT,
    owner_id         INT UNSIGNED      NOT NULL,
    agent_id         INT UNSIGNED      NOT NULL,
    building_name    VARCHAR(100)      NOT NULL,
    area_name        VARCHAR(50)       NOT NULL,
    property_type    VARCHAR(20)       NOT NULL,
    bedrooms         TINYINT UNSIGNED  NOT NULL DEFAULT 0,
    size_sqft        SMALLINT UNSIGNED NOT NULL,
    annual_rent      DECIMAL(10,2)     NOT NULL,
    property_status  VARCHAR(20)       NOT NULL DEFAULT 'Available',
    PRIMARY KEY (property_id),
    FOREIGN KEY (owner_id)
        REFERENCES owners(owner_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    FOREIGN KEY (agent_id)
        REFERENCES agents(agent_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT chk_properties_type
        CHECK (property_type IN ('Apartment', 'Studio', 'Villa', 'Townhouse', 'Penthouse')),
    CONSTRAINT chk_properties_bedrooms CHECK (bedrooms BETWEEN 0 AND 10),
    CONSTRAINT chk_properties_size     CHECK (size_sqft > 0),
    CONSTRAINT chk_properties_rent     CHECK (annual_rent > 0),
    CONSTRAINT chk_properties_status
        CHECK (property_status IN ('Available', 'Occupied', 'Under Maintenance'))
) ENGINE=InnoDB;

-- Table 4: tenants
CREATE TABLE tenants (
    tenant_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    email          VARCHAR(100) NOT NULL UNIQUE,
    phone_number   VARCHAR(15)  NOT NULL,
    date_of_birth  DATE         NOT NULL,
    nationality    VARCHAR(50),
    occupation     VARCHAR(60),
    PRIMARY KEY (tenant_id),
    CONSTRAINT chk_tenants_email CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT chk_tenants_phone CHECK (phone_number LIKE '+971%')
) ENGINE=InnoDB;

-- Table 5: leases (associative entity between tenants and properties)
CREATE TABLE leases (
    lease_id          INT UNSIGNED     NOT NULL AUTO_INCREMENT,
    property_id       INT UNSIGNED     NOT NULL,
    tenant_id         INT UNSIGNED     NOT NULL,
    agent_id          INT UNSIGNED     NOT NULL,
    start_date        DATE             NOT NULL,
    end_date          DATE             NOT NULL,
    annual_rent       DECIMAL(10,2)    NOT NULL,
    security_deposit  DECIMAL(10,2)    NOT NULL DEFAULT 0,
    num_cheques       TINYINT UNSIGNED NOT NULL DEFAULT 4,
    lease_status      VARCHAR(20)      NOT NULL DEFAULT 'Active',
    PRIMARY KEY (lease_id),
    FOREIGN KEY (property_id)
        REFERENCES properties(property_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    FOREIGN KEY (tenant_id)
        REFERENCES tenants(tenant_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    FOREIGN KEY (agent_id)
        REFERENCES agents(agent_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT chk_leases_dates   CHECK (end_date > start_date),
    CONSTRAINT chk_leases_rent    CHECK (annual_rent > 0),
    CONSTRAINT chk_leases_deposit CHECK (security_deposit >= 0 AND security_deposit <= annual_rent * 0.10),
    CONSTRAINT chk_leases_cheques CHECK (num_cheques IN (1, 2, 4, 6, 12)),
    CONSTRAINT chk_leases_status  CHECK (lease_status IN ('Active', 'Expired', 'Terminated'))
) ENGINE=InnoDB;

-- Table 6: rent_payments
CREATE TABLE rent_payments (
    payment_id      INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    lease_id        INT UNSIGNED  NOT NULL,
    payment_date    DATE          NOT NULL,
    amount          DECIMAL(10,2) NOT NULL,
    payment_method  VARCHAR(20)   NOT NULL,
    cheque_number   VARCHAR(20)   UNIQUE,
    payment_status  VARCHAR(20)   NOT NULL DEFAULT 'Pending',
    PRIMARY KEY (payment_id),
    FOREIGN KEY (lease_id)
        REFERENCES leases(lease_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT chk_payments_amount CHECK (amount > 0),
    CONSTRAINT chk_payments_method
        CHECK (payment_method IN ('Cheque', 'Bank Transfer', 'Card', 'Cash')),
    CONSTRAINT chk_payments_cheque
        CHECK (payment_method <> 'Cheque' OR cheque_number IS NOT NULL),
    CONSTRAINT chk_payments_status CHECK (payment_status IN ('Paid', 'Pending', 'Bounced'))
) ENGINE=InnoDB;

-- Table 7: maintenance_requests
CREATE TABLE maintenance_requests (
    request_id      INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    property_id     INT UNSIGNED  NOT NULL,
    tenant_id       INT UNSIGNED,
    request_date    DATE          DEFAULT (CURRENT_DATE),
    category        VARCHAR(20)   NOT NULL,
    description     VARCHAR(255)  NOT NULL,
    priority        VARCHAR(10)   NOT NULL DEFAULT 'Medium',
    cost            DECIMAL(10,2) NOT NULL DEFAULT 0,
    request_status  VARCHAR(20)   NOT NULL DEFAULT 'Open',
    PRIMARY KEY (request_id),
    FOREIGN KEY (property_id)
        REFERENCES properties(property_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (tenant_id)
        REFERENCES tenants(tenant_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    CONSTRAINT chk_requests_category
        CHECK (category IN ('Plumbing', 'Electrical', 'AC', 'Appliance', 'Painting', 'Pest Control', 'Other')),
    CONSTRAINT chk_requests_priority CHECK (priority IN ('Low', 'Medium', 'High')),
    CONSTRAINT chk_requests_cost     CHECK (cost >= 0),
    CONSTRAINT chk_requests_status   CHECK (request_status IN ('Open', 'In Progress', 'Completed'))
) ENGINE=InnoDB;

-- Additional table: lease_audit (history of every lease, filled by triggers)
CREATE TABLE lease_audit (
    audit_id     INT UNSIGNED NOT NULL AUTO_INCREMENT,
    lease_id     INT UNSIGNED NOT NULL,
    action_type  VARCHAR(20)  NOT NULL,
    old_status   VARCHAR(20),
    new_status   VARCHAR(20)  NOT NULL,
    action_time  DATETIME     DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (audit_id),
    FOREIGN KEY (lease_id)
        REFERENCES leases(lease_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT chk_audit_action CHECK (action_type IN ('CREATED', 'STATUS CHANGED'))
) ENGINE=InnoDB;

-- Useful commands
SHOW TABLES;
DESCRIBE leases;


-- =====================================================================
--  BUSINESS RULE TRIGGERS
--  (placed before data insertion so they also work while inserting)
-- =====================================================================

DELIMITER $$

-- BR17: a tenant must be at least 18 years old
CREATE TRIGGER trg_tenants_check_age
BEFORE INSERT ON tenants
FOR EACH ROW
BEGIN
    IF TIMESTAMPDIFF(YEAR, NEW.date_of_birth, CURDATE()) < 18 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Tenant must be at least 18 years old';
    END IF;
END$$

-- BR18: no lease on a property under maintenance, and no two active leases
CREATE TRIGGER trg_leases_before_insert
BEFORE INSERT ON leases
FOR EACH ROW
BEGIN
    IF (SELECT property_status FROM properties
        WHERE property_id = NEW.property_id) = 'Under Maintenance' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Property is under maintenance and cannot be leased';
    END IF;

    IF NEW.lease_status = 'Active' AND
       (SELECT COUNT(*) FROM leases
        WHERE property_id = NEW.property_id AND lease_status = 'Active') > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'This property already has an active lease';
    END IF;
END$$

-- BR19 + BR20: active lease -> property Occupied, and log the new lease
CREATE TRIGGER trg_leases_after_insert
AFTER INSERT ON leases
FOR EACH ROW
BEGIN
    IF NEW.lease_status = 'Active' THEN
        UPDATE properties
        SET property_status = 'Occupied'
        WHERE property_id = NEW.property_id;
    END IF;

    INSERT INTO lease_audit (lease_id, action_type, old_status, new_status)
    VALUES (NEW.lease_id, 'CREATED', NULL, NEW.lease_status);
END$$

-- BR19 + BR20: lease ends -> property Available again, and log the change
CREATE TRIGGER trg_leases_after_update
AFTER UPDATE ON leases
FOR EACH ROW
BEGIN
    IF OLD.lease_status <> NEW.lease_status THEN
        INSERT INTO lease_audit (lease_id, action_type, old_status, new_status)
        VALUES (NEW.lease_id, 'STATUS CHANGED', OLD.lease_status, NEW.lease_status);

        IF OLD.lease_status = 'Active' AND NEW.lease_status IN ('Expired', 'Terminated') THEN
            UPDATE properties
            SET property_status = 'Available'
            WHERE property_id = NEW.property_id;
        END IF;
    END IF;
END$$

-- BR21: no payment can be recorded for a terminated lease
CREATE TRIGGER trg_payments_before_insert
BEFORE INSERT ON rent_payments
FOR EACH ROW
BEGIN
    IF (SELECT lease_status FROM leases
        WHERE lease_id = NEW.lease_id) = 'Terminated' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot record a payment for a terminated lease';
    END IF;
END$$

DELIMITER ;

SHOW TRIGGERS;


-- =====================================================================
--  SAMPLE DATA
-- =====================================================================

INSERT INTO agents (first_name, last_name, email, phone_number, brn_number, hire_date, commission_rate) VALUES
('Omar',    'Haddad',    'omar.haddad@dunepoint.ae',    '+971501112201', 'BRN-48211', '2019-03-10', 2.00),
('Layla',   'Mansour',   'layla.mansour@dunepoint.ae',  '+971501112202', 'BRN-48354', '2020-06-01', 2.50),
('Rahul',   'Menon',     'rahul.menon@dunepoint.ae',    '+971501112203', 'BRN-49102', '2018-11-15', 2.00),
('Fatima',  'Al Zaabi',  'fatima.alzaabi@dunepoint.ae', '+971501112204', 'BRN-50277', '2021-01-20', 3.00),
('Daniel',  'Okafor',    'daniel.okafor@dunepoint.ae',  '+971501112205', 'BRN-51630', '2022-04-05', 2.00),
('Mariam',  'Qasim',     'mariam.qasim@dunepoint.ae',   '+971501112206', 'BRN-46019', '2017-09-12', 3.50),
('Yusuf',   'Karim',     'yusuf.karim@dunepoint.ae',    '+971501112207', 'BRN-53388', '2023-02-01', 1.50),
('Sofia',   'Petrova',   'sofia.petrova@dunepoint.ae',  '+971501112208', 'BRN-50914', '2021-08-23', 2.50),
('Hassan',  'Al Amiri',  'hassan.alamiri@dunepoint.ae', '+971501112209', 'BRN-44876', '2016-05-30', 4.00),
('Aisha',   'Rahman',    'aisha.rahman@dunepoint.ae',   '+971501112210', 'BRN-55402', '2024-01-15', 1.50);

INSERT INTO owners (first_name, last_name, email, phone_number, nationality) VALUES
('Khalid', 'Al Suwaidi',  'khalid.suwaidi@mail.com',   '+971502223301', 'Emirati'),
('Priya',  'Sharma',      'priya.sharma@mail.com',     '+971502223302', 'Indian'),
('James',  'Whitmore',    'james.whitmore@mail.com',   '+447700900123', 'British'),
('Noura',  'Al Falasi',   'noura.falasi@mail.com',     '+971502223304', 'Emirati'),
('Ahmed',  'Farouk',      'ahmed.farouk@mail.com',     '+971502223305', 'Egyptian'),
('Elena',  'Rossi',       'elena.rossi@mail.com',      '+393331234567', 'Italian'),
('Saeed',  'Al Mazrouei', 'saeed.mazrouei@mail.com',   '+971502223307', 'Emirati'),
('Chen',   'Wei',         'chen.wei@mail.com',         '+971502223308', 'Chinese'),
('Rania',  'Haddad',      'rania.haddad@mail.com',     '+971502223309', 'Lebanese'),
('Viktor', 'Ivanov',      'viktor.ivanov@mail.com',    '+971502223310', 'Russian');

INSERT INTO properties (owner_id, agent_id, building_name, area_name, property_type, bedrooms, size_sqft, annual_rent, property_status) VALUES
(1,  1,  'Marina Pearl Tower',       'Dubai Marina',            'Apartment', 2, 1250, 140000.00, 'Available'),
(2,  2,  'Lavender Court',           'Jumeirah Village Circle', 'Studio',    0,  450,  45000.00, 'Available'),
(3,  3,  'Palm Grove Villas',        'Arabian Ranches',         'Villa',     4, 3800, 260000.00, 'Available'),
(4,  1,  'Skyline View Residences',  'Downtown Dubai',          'Apartment', 1,  850, 120000.00, 'Available'),
(5,  4,  'Maple Row',                'Dubai Hills Estate',      'Townhouse', 3, 2400, 210000.00, 'Available'),
(1,  5,  'Canal Point Tower',        'Business Bay',            'Apartment', 2, 1150, 115000.00, 'Available'),
(6,  6,  'Persia Block K',           'International City',      'Studio',    0,  400,  32000.00, 'Available'),
(7,  2,  'Barsha Heights Building 4','Al Barsha',               'Apartment', 1,  780,  70000.00, 'Available'),
(8,  9,  'Crescent Sky',             'Palm Jumeirah',           'Penthouse', 4, 5200, 650000.00, 'Available'),
(9,  7,  'Al Rigga Plaza',           'Deira',                   'Apartment', 2, 1100,  68000.00, 'Available'),
(10, 8,  'Mirdif Garden Villas',     'Mirdif',                  'Villa',     5, 4500, 230000.00, 'Available'),
(4,  10, 'Lake Shore Tower',         'Jumeirah Lake Towers',    'Apartment', 1,  900,  85000.00, 'Under Maintenance');

INSERT INTO tenants (first_name, last_name, email, phone_number, date_of_birth, nationality, occupation) VALUES
('Ali',      'Hassan',     'ali.hassan@mail.com',      '+971551000101', '1990-04-12', 'Jordanian', 'Software Engineer'),
('Sara',     'Ahmed',      'sara.ahmed@mail.com',      '+971551000102', '1995-09-03', 'Egyptian',  'Accountant'),
('Michael',  'Brown',      'michael.brown@mail.com',   '+971551000103', '1985-01-22', 'American',  'Teacher'),
('Anjali',   'Nair',       'anjali.nair@mail.com',     '+971551000104', '1992-07-15', 'Indian',    'Nurse'),
('Mohammed', 'Saleh',      'mohammed.saleh@mail.com',  '+971551000105', '1988-12-01', 'Emirati',   'Civil Engineer'),
('Grace',    'Mensah',     'grace.mensah@mail.com',    '+971551000106', '1997-03-28', 'Ghanaian',  'Marketing Executive'),
('Omar',     'Siddiqui',   'omar.siddiqui@mail.com',   '+971551000107', '1983-06-10', 'Pakistani', 'Pilot'),
('Lina',     'Khoury',     'lina.khoury@mail.com',     '+971551000108', '1999-11-19', 'Lebanese',  'Graphic Designer'),
('Tom',      'Becker',     'tom.becker@mail.com',      '+971551000109', '1979-08-05', 'German',    'Bank Manager'),
('Huda',     'Al Hashimi', 'huda.hashimi@mail.com',    '+971551000110', '1994-02-14', 'Emirati',   'Pharmacist'),
('Carlos',   'Mendes',     'carlos.mendes@mail.com',   '+971551000111', '1991-10-30', 'Brazilian', 'Chef'),
('Mei',      'Tanaka',     'mei.tanaka@mail.com',      '+971551000112', '2000-05-08', 'Japanese',  'Data Analyst');

-- Leases 1-4 are old (expired) leases, leases 5-12 are current (active) leases.
-- The triggers mark the leased properties as 'Occupied' and fill lease_audit.
INSERT INTO leases (property_id, tenant_id, agent_id, start_date, end_date, annual_rent, security_deposit, num_cheques, lease_status) VALUES
(7,  3,  6, '2024-02-01', '2025-01-31',  30000.00,  1500.00, 4,  'Expired'),
(9,  9,  9, '2024-06-01', '2025-05-31', 620000.00, 31000.00, 2,  'Expired'),
(1,  1,  1, '2024-09-01', '2025-08-31', 130000.00,  6500.00, 4,  'Expired'),
(11, 7,  8, '2025-01-01', '2025-12-31', 220000.00, 11000.00, 2,  'Expired'),
(1,  2,  1, '2026-01-01', '2026-12-31', 140000.00,  7000.00, 4,  'Active'),
(2,  8,  2, '2026-03-01', '2027-02-28',  45000.00,  2250.00, 12, 'Active'),
(3,  5,  3, '2026-02-15', '2027-02-14', 260000.00, 13000.00, 2,  'Active'),
(4,  4,  1, '2026-05-01', '2027-04-30', 120000.00,  6000.00, 4,  'Active'),
(5,  6,  4, '2026-06-01', '2027-05-31', 210000.00, 10500.00, 4,  'Active'),
(6,  1,  5, '2026-07-01', '2027-06-30', 115000.00,  5750.00, 6,  'Active'),
(8,  10, 2, '2026-08-15', '2027-08-14',  70000.00,  3500.00, 4,  'Active'),
(10, 11, 7, '2026-10-01', '2027-09-30',  68000.00,  3400.00, 12, 'Active');

INSERT INTO rent_payments (lease_id, payment_date, amount, payment_method, cheque_number, payment_status) VALUES
(1,  '2024-02-01',   7500.00, 'Cheque',        'CHQ-100231', 'Paid'),
(2,  '2024-06-01', 310000.00, 'Bank Transfer', NULL,         'Paid'),
(3,  '2024-09-01',  32500.00, 'Cheque',        'CHQ-200118', 'Paid'),
(4,  '2025-01-01', 110000.00, 'Cheque',        'CHQ-300542', 'Paid'),
(5,  '2026-01-01',  35000.00, 'Cheque',        'CHQ-400871', 'Paid'),
(5,  '2026-04-01',  35000.00, 'Cheque',        'CHQ-400872', 'Paid'),
(5,  '2026-07-01',  35000.00, 'Cheque',        'CHQ-400873', 'Paid'),
(5,  '2026-10-01',  35000.00, 'Cheque',        'CHQ-400874', 'Pending'),
(6,  '2026-03-01',   3750.00, 'Card',          NULL,         'Paid'),
(7,  '2026-02-15', 130000.00, 'Bank Transfer', NULL,         'Paid'),
(8,  '2026-05-01',  30000.00, 'Cheque',        'CHQ-500113', 'Paid'),
(9,  '2026-06-01',  52500.00, 'Cheque',        'CHQ-600247', 'Paid'),
(10, '2026-07-01',  19166.67, 'Cheque',        'CHQ-700390', 'Paid'),
(11, '2026-08-15',  17500.00, 'Cheque',        'CHQ-800415', 'Bounced'),
(12, '2026-10-01',   5666.67, 'Cash',          NULL,         'Paid');

INSERT INTO maintenance_requests (property_id, tenant_id, request_date, category, description, priority, cost, request_status) VALUES
(1,  2,    '2026-02-10', 'AC',           'AC not cooling in the master bedroom',      'High',   850.00, 'Completed'),
(3,  5,    '2026-03-05', 'Plumbing',     'Leaking pipe under the kitchen sink',       'Medium', 400.00, 'Completed'),
(2,  8,    '2026-04-18', 'Electrical',   'Power socket in the living room not working','Medium',  0.00, 'Open'),
(4,  4,    '2026-06-02', 'Appliance',    'Washing machine drum not spinning',         'Low',    300.00, 'Completed'),
(5,  6,    '2026-07-20', 'AC',           'AC unit making a loud noise',               'High',  1200.00, 'Completed'),
(12, NULL, '2026-10-25', 'Painting',     'Full repaint before the next tenant',       'Low',   6500.00, 'In Progress'),
(6,  1,    '2026-08-11', 'Plumbing',     'Low water pressure in the bathroom',        'Medium', 250.00, 'Completed'),
(10, 11,   '2026-10-15', 'Pest Control', 'Cockroaches found in the kitchen',          'High',   350.00, 'Open'),
(8,  10,   '2026-09-03', 'Electrical',   'Bathroom light flickering',                 'Low',    150.00, 'Completed'),
(3,  5,    '2026-09-28', 'Other',        'Garden irrigation system is broken',        'Medium', 900.00, 'In Progress'),
(12, NULL, '2026-11-02', 'Plumbing',     'Replace the water heater',                  'High',  1800.00, 'Open'),
(12, NULL, '2026-11-02', 'Plumbing',     'Replace the water heater',                  'High',  1800.00, 'Open');

-- Useful commands
SELECT * FROM agents;
SELECT * FROM owners;
SELECT * FROM properties;
SELECT * FROM tenants;
SELECT * FROM leases;
SELECT * FROM rent_payments;
SELECT * FROM maintenance_requests;
SELECT * FROM lease_audit;


-- =====================================================================
--  SQL REPORTS
-- =====================================================================

-- ---------------------------------------------------------------------
-- UPDATE statements for existing records
-- ---------------------------------------------------------------------

-- The electrical repair (request 3) is finished and cost AED 420
UPDATE maintenance_requests
SET request_status = 'Completed', cost = 420.00
WHERE request_id = 3;

-- The owner of the vacant studio (property 7) raises the rent by 5%
UPDATE properties
SET annual_rent = annual_rent * 1.05
WHERE property_id = 7;

-- Tenant of lease 11 relocates abroad, so the lease is terminated.
-- The trigger sets property 8 back to 'Available' and logs the change.
UPDATE leases
SET lease_status = 'Terminated'
WHERE lease_id = 11;

SELECT property_id, building_name, property_status FROM properties WHERE property_id = 8;
SELECT * FROM lease_audit WHERE lease_id = 11;

-- ---------------------------------------------------------------------
-- DELETE statement for an existing record
-- ---------------------------------------------------------------------

-- Request 12 was entered twice by mistake (same as request 11)
DELETE FROM maintenance_requests
WHERE request_id = 12;

-- ---------------------------------------------------------------------
-- Define an index
-- ---------------------------------------------------------------------

-- Tenants usually search properties by area, so area_name is indexed
CREATE INDEX idx_properties_area_name
ON properties (area_name);

SHOW INDEX FROM properties;

-- ---------------------------------------------------------------------
-- ALTER the design of a table by adding a new attribute
-- ---------------------------------------------------------------------

ALTER TABLE properties
ADD COLUMN is_furnished BOOLEAN DEFAULT FALSE
AFTER size_sqft;

UPDATE properties
SET is_furnished = TRUE
WHERE property_id IN (1, 4, 9);

-- ---------------------------------------------------------------------
-- Change the name of a column
-- (CHANGE COLUMN is used because RENAME COLUMN is not supported
--  in MariaDB 10.4 that comes with XAMPP)
-- ---------------------------------------------------------------------

ALTER TABLE tenants
CHANGE COLUMN occupation job_title VARCHAR(60);

DESCRIBE tenants;

-- ---------------------------------------------------------------------
-- Rename one of the tables
-- ---------------------------------------------------------------------

RENAME TABLE maintenance_requests TO maintenance_tickets;

SHOW TABLES;

-- ---------------------------------------------------------------------
-- Business rules as constraints
-- All business rules BR1-BR21 are implemented above as PRIMARY KEY,
-- FOREIGN KEY, UNIQUE, NOT NULL, DEFAULT and CHECK constraints in the
-- CREATE TABLE statements, and as triggers. Test cases that try to break
-- each rule are in negative_tests.sql.
-- ---------------------------------------------------------------------


-- ---------------------------------------------------------------------
-- VIEWS
-- ---------------------------------------------------------------------

-- View 1: built on two tables using JOIN
-- Every lease with the name and phone of the tenant who signed it
CREATE VIEW view_tenant_leases AS
SELECT leases.lease_id,
       CONCAT(tenants.first_name, ' ', tenants.last_name) AS tenant_name,
       tenants.phone_number,
       leases.property_id,
       leases.start_date,
       leases.end_date,
       leases.annual_rent,
       leases.lease_status
FROM leases
JOIN tenants
ON leases.tenant_id = tenants.tenant_id;

-- View 2: uses WHERE and ORDER BY
-- Properties that are available to rent, cheapest first
CREATE VIEW view_available_properties AS
SELECT property_id,
       building_name,
       area_name,
       property_type,
       bedrooms,
       size_sqft,
       annual_rent
FROM properties
WHERE property_status = 'Available'
ORDER BY annual_rent ASC;

-- View 3 (extra): agent performance with GROUP BY
-- Number of leases, total rent and estimated commission for each agent
CREATE VIEW view_agent_performance AS
SELECT agents.agent_id,
       CONCAT(agents.first_name, ' ', agents.last_name) AS agent_name,
       COUNT(leases.lease_id) AS total_leases,
       SUM(leases.annual_rent) AS total_rent_value,
       ROUND(SUM(leases.annual_rent) * agents.commission_rate / 100, 2) AS estimated_commission
FROM agents
JOIN leases
ON agents.agent_id = leases.agent_id
GROUP BY agents.agent_id, agents.first_name, agents.last_name, agents.commission_rate;

SELECT * FROM view_tenant_leases;
SELECT * FROM view_available_properties;
SELECT * FROM view_agent_performance ORDER BY total_rent_value DESC;


-- ---------------------------------------------------------------------
-- REPORT QUERIES
-- ---------------------------------------------------------------------

-- Report 1: number of properties of each type
SELECT property_type, COUNT(*) AS number_of_properties
FROM properties
GROUP BY property_type;

-- Report 2: number of different areas where the agency has properties
SELECT COUNT(DISTINCT area_name) AS number_of_areas
FROM properties;

-- Report 3: each property with its owner's name (JOIN)
SELECT properties.property_id,
       properties.building_name,
       properties.area_name,
       CONCAT(owners.first_name, ' ', owners.last_name) AS owner_name
FROM properties
JOIN owners
ON properties.owner_id = owners.owner_id;

-- Report 4: leases that have collected more than AED 50,000 in paid rent (HAVING)
SELECT lease_id, SUM(amount) AS total_paid
FROM rent_payments
WHERE payment_status = 'Paid'
GROUP BY lease_id
HAVING SUM(amount) > 50000;

-- Report 5: maintenance tickets that are not completed yet, with the area
SELECT maintenance_tickets.request_id,
       properties.area_name,
       maintenance_tickets.category,
       maintenance_tickets.priority,
       maintenance_tickets.request_status
FROM maintenance_tickets
JOIN properties
ON maintenance_tickets.property_id = properties.property_id
WHERE maintenance_tickets.request_status <> 'Completed'
ORDER BY maintenance_tickets.request_date;

-- Report 6: payments that need follow-up (pending or bounced)
SELECT payment_id, lease_id, payment_date, amount, payment_status
FROM rent_payments
WHERE payment_status IN ('Pending', 'Bounced');
