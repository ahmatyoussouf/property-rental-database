-- Negative tests: every statement below breaks a business rule, so every
-- one must FAIL. Load dunepoint.sql first, then run:
--   mysql -u root -p --force property_rental_db < negative_tests.sql
-- Expected result: 14 errors and no new or deleted rows.

-- T1 (BR11) negative rent -> CHECK chk_properties_rent fails
INSERT INTO properties (owner_id, agent_id, building_name, area_name, property_type, bedrooms, size_sqft, annual_rent) VALUES (1, 1, 'Test Tower', 'Al Qusais', 'Apartment', 1, 700, -5000);

-- T2 (BR11) invalid property type -> CHECK chk_properties_type fails
INSERT INTO properties (owner_id, agent_id, building_name, area_name, property_type, bedrooms, size_sqft, annual_rent) VALUES (1, 1, 'Test Tower', 'Al Qusais', 'Castle', 1, 700, 50000);

-- T3 (BR13) lease ends before it starts -> CHECK chk_leases_dates fails
INSERT INTO leases (property_id, tenant_id, agent_id, start_date, end_date, annual_rent, security_deposit, num_cheques, lease_status) VALUES (7, 12, 6, '2026-12-01', '2026-06-01', 33600, 1680, 4, 'Active');

-- T4 (BR13) 5 cheques is not allowed -> CHECK chk_leases_cheques fails
INSERT INTO leases (property_id, tenant_id, agent_id, start_date, end_date, annual_rent, security_deposit, num_cheques, lease_status) VALUES (7, 12, 6, '2026-12-01', '2027-11-30', 33600, 1680, 5, 'Active');

-- T5 (BR14) deposit above 10% of rent -> CHECK chk_leases_deposit fails
INSERT INTO leases (property_id, tenant_id, agent_id, start_date, end_date, annual_rent, security_deposit, num_cheques, lease_status) VALUES (7, 12, 6, '2026-12-01', '2027-11-30', 33600, 5000, 4, 'Active');

-- T6 (BR18) property 1 already has an active lease -> trigger error
INSERT INTO leases (property_id, tenant_id, agent_id, start_date, end_date, annual_rent, security_deposit, num_cheques, lease_status) VALUES (1, 12, 1, '2026-12-01', '2027-11-30', 140000, 7000, 4, 'Active');

-- T7 (BR18) property 12 is under maintenance -> trigger error
INSERT INTO leases (property_id, tenant_id, agent_id, start_date, end_date, annual_rent, security_deposit, num_cheques, lease_status) VALUES (12, 12, 10, '2026-12-01', '2027-11-30', 85000, 4250, 4, 'Active');

-- T8 (BR17) tenant younger than 18 -> trigger error
INSERT INTO tenants (first_name, last_name, email, phone_number, date_of_birth, nationality, job_title) VALUES ('Adam', 'Young', 'adam.young@mail.com', '+971551000199', '2012-01-01', 'Canadian', 'Student');

-- T9 (BR8) duplicate email -> UNIQUE constraint fails
INSERT INTO tenants (first_name, last_name, email, phone_number, date_of_birth, nationality, job_title) VALUES ('Ali', 'Hassan', 'ali.hassan@mail.com', '+971551000198', '1990-01-01', 'Jordanian', 'Engineer');

-- T10 (BR9) phone number is not a UAE number -> CHECK chk_tenants_phone fails
INSERT INTO tenants (first_name, last_name, email, phone_number, date_of_birth, nationality, job_title) VALUES ('Nina', 'Park', 'nina.park@mail.com', '+821012345678', '1996-01-01', 'Korean', 'Designer');

-- T11 (BR15) cheque payment without a cheque number -> CHECK chk_payments_cheque fails
INSERT INTO rent_payments (lease_id, payment_date, amount, payment_method, cheque_number, payment_status) VALUES (8, '2026-11-01', 30000, 'Cheque', NULL, 'Pending');

-- T12 (BR21) payment for terminated lease 11 -> trigger error
INSERT INTO rent_payments (lease_id, payment_date, amount, payment_method, cheque_number, payment_status) VALUES (11, '2026-11-15', 17500, 'Bank Transfer', NULL, 'Paid');

-- T13 (BR1) owner 1 still owns properties -> FOREIGN KEY (RESTRICT) blocks the delete
DELETE FROM owners WHERE owner_id = 1;

-- T14 (BR10) commission rate above 5% -> CHECK chk_agents_commission fails
INSERT INTO agents (first_name, last_name, email, phone_number, brn_number, hire_date, commission_rate) VALUES ('Test', 'Agent', 'test.agent@dunepoint.ae', '+971501112299', 'BRN-99999', '2026-11-01', 7.50);
