-- ============================================================================
-- CASE 09: АВТОКӨЛІКТЕРДІ ЖАЛҒА БЕРУДІ БАСҚАРУ ЖҮЙЕСІ
-- PostgreSQL / pgAdmin 4 | Database: car_rental_db
-- 15 кесте, 4035 тест жазбасы (қайта іске қосылғанда тест деректері жаңартылады)
-- НАЗАР АУДАРЫҢЫЗ: TRUNCATE барлық осы кестелердегі бұрынғы жазбаларды өшіреді.
-- Query Tool ішінде толық скриптті бір рет орындаңыз (Execute Script).
-- ============================================================================

BEGIN;


-- ===========================================================================
-- 1. 15 КЕСТЕНІ КҰРУ
-- ===========================================================================

CREATE TABLE IF NOT EXISTS branches (
    branch_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    branch_name VARCHAR(100) NOT NULL,
    city VARCHAR(60) NOT NULL,
    address VARCHAR(200) NOT NULL,
    phone VARCHAR(20) UNIQUE,
    opening_date DATE DEFAULT CURRENT_DATE
);

CREATE TABLE IF NOT EXISTS employees (
    employee_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    branch_id INT NOT NULL REFERENCES branches(branch_id),
    first_name VARCHAR(60) NOT NULL,
    last_name VARCHAR(60) NOT NULL,
    position VARCHAR(80) NOT NULL,
    email VARCHAR(120) UNIQUE,
    salary NUMERIC(12,2) CHECK (salary >= 0),
    hire_date DATE DEFAULT CURRENT_DATE
);

CREATE TABLE IF NOT EXISTS customers (
    customer_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(60) NOT NULL,
    last_name VARCHAR(60) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(120) UNIQUE,
    license_number VARCHAR(50) NOT NULL UNIQUE,
    birth_date DATE NOT NULL,
    registration_date DATE DEFAULT CURRENT_DATE
);

CREATE TABLE IF NOT EXISTS car_brands (
    brand_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand_name VARCHAR(80) NOT NULL UNIQUE,
    country VARCHAR(80) NOT NULL,
    founded_year INT CHECK (founded_year BETWEEN 1800 AND 2100),
    website VARCHAR(150),
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS car_categories (
    category_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_name VARCHAR(80) NOT NULL UNIQUE,
    description TEXT,
    daily_base_price NUMERIC(12,2) NOT NULL CHECK (daily_base_price > 0),
    deposit_amount NUMERIC(12,2) DEFAULT 0 CHECK (deposit_amount >= 0),
    max_passengers INT CHECK (max_passengers BETWEEN 1 AND 20)
);

CREATE TABLE IF NOT EXISTS cars (
    car_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand_id INT NOT NULL REFERENCES car_brands(brand_id),
    category_id INT NOT NULL REFERENCES car_categories(category_id),
    branch_id INT NOT NULL REFERENCES branches(branch_id),
    model VARCHAR(100) NOT NULL,
    manufacture_year INT CHECK (manufacture_year BETWEEN 1990 AND 2100),
    license_plate VARCHAR(20) NOT NULL UNIQUE,
    vin VARCHAR(17) NOT NULL UNIQUE,
    mileage_km INT DEFAULT 0 CHECK (mileage_km >= 0),
    status VARCHAR(20) DEFAULT 'available' CHECK (status IN ('available', 'rented', 'maintenance', 'inactive'))
);

CREATE TABLE IF NOT EXISTS reservations (
    reservation_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    car_id INT NOT NULL REFERENCES cars(car_id),
    pickup_branch_id INT NOT NULL REFERENCES branches(branch_id),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'cancelled', 'completed')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CHECK (end_date >= start_date)
);

CREATE TABLE IF NOT EXISTS rentals (
    rental_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    employee_id INT REFERENCES employees(employee_id),
    reservation_id INT UNIQUE REFERENCES reservations(reservation_id),
    rental_date DATE NOT NULL,
    planned_return_date DATE NOT NULL,
    actual_return_date DATE,
    total_amount NUMERIC(12,2) DEFAULT 0 CHECK (total_amount >= 0),
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'completed', 'cancelled')),
    CHECK (planned_return_date >= rental_date),
    CHECK (actual_return_date IS NULL OR actual_return_date >= rental_date)
);

CREATE TABLE IF NOT EXISTS rental_details (
    rental_detail_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    rental_id INT NOT NULL REFERENCES rentals(rental_id),
    car_id INT NOT NULL REFERENCES cars(car_id),
    daily_rate NUMERIC(12,2) NOT NULL CHECK (daily_rate > 0),
    rental_days INT NOT NULL CHECK (rental_days > 0),
    discount_percent NUMERIC(5,2) DEFAULT 0 CHECK (discount_percent BETWEEN 0 AND 100),
    subtotal NUMERIC(12,2) NOT NULL CHECK (subtotal >= 0),
    UNIQUE(rental_id, car_id)
);

CREATE TABLE IF NOT EXISTS payments (
    payment_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    rental_id INT NOT NULL REFERENCES rentals(rental_id),
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    payment_method VARCHAR(20) NOT NULL CHECK (payment_method IN ('cash', 'card', 'transfer')),
    payment_status VARCHAR(20) DEFAULT 'pending' CHECK (payment_status IN ('pending', 'paid', 'refunded')),
    transaction_reference VARCHAR(100) UNIQUE
);

CREATE TABLE IF NOT EXISTS insurance (
    insurance_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    car_id INT NOT NULL REFERENCES cars(car_id),
    provider_name VARCHAR(120) NOT NULL,
    policy_number VARCHAR(80) NOT NULL UNIQUE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    insurance_cost NUMERIC(12,2) CHECK (insurance_cost >= 0),
    coverage_type VARCHAR(80),
    CHECK (end_date >= start_date)
);

CREATE TABLE IF NOT EXISTS maintenance (
    maintenance_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    car_id INT NOT NULL REFERENCES cars(car_id),
    service_date DATE NOT NULL,
    service_type VARCHAR(100) NOT NULL,
    description TEXT,
    cost NUMERIC(12,2) DEFAULT 0 CHECK (cost >= 0),
    mileage_km INT CHECK (mileage_km >= 0),
    next_service_date DATE
);

CREATE TABLE IF NOT EXISTS repairs (
    repair_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    car_id INT NOT NULL REFERENCES cars(car_id),
    repair_date DATE NOT NULL,
    problem_description TEXT NOT NULL,
    repair_description TEXT,
    repair_cost NUMERIC(12,2) DEFAULT 0 CHECK (repair_cost >= 0),
    service_center VARCHAR(120),
    repair_status VARCHAR(20) DEFAULT 'planned' CHECK (repair_status IN ('planned', 'in_progress', 'completed'))
);

CREATE TABLE IF NOT EXISTS fines (
    fine_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    rental_id INT NOT NULL REFERENCES rentals(rental_id),
    car_id INT NOT NULL REFERENCES cars(car_id),
    fine_date DATE NOT NULL,
    fine_type VARCHAR(100) NOT NULL,
    description TEXT,
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    is_paid BOOLEAN DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS car_returns (
    return_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    rental_id INT NOT NULL UNIQUE REFERENCES rentals(rental_id),
    employee_id INT REFERENCES employees(employee_id),
    return_date TIMESTAMP NOT NULL,
    mileage_after INT NOT NULL CHECK (mileage_after >= 0),
    fuel_level_percent INT CHECK (fuel_level_percent BETWEEN 0 AND 100),
    damage_found BOOLEAN DEFAULT FALSE,
    damage_description TEXT,
    additional_charge NUMERIC(12,2) DEFAULT 0 CHECK (additional_charge >= 0)
);

ALTER TABLE car_brands DROP CONSTRAINT IF EXISTS car_brands_founded_year_check;

ALTER TABLE car_brands ADD CONSTRAINT car_brands_founded_year_check CHECK (founded_year BETWEEN 1800 AND 2100);


-- ===========================================================================
-- 2. БҰРЫНҒЫ ТЕСТ ДЕРЕКТЕРІН ӨШІРУ
-- ===========================================================================

TRUNCATE TABLE
    car_returns,
    fines,
    repairs,
    maintenance,
    insurance,
    payments,
    rental_details,
    rentals,
    reservations,
    cars,
    employees,
    customers,
    car_categories,
    car_brands,
    branches
RESTART IDENTITY CASCADE;


-- ===========================================================================
-- 3. 4035 ТЕСТ ЖАЗБАСЫН ЕНГІЗУ
-- ===========================================================================

INSERT INTO branches (
    branch_name, city, address, phone
)
SELECT 'Royal Rent Branch ' || g, (ARRAY['Almaty', 'Astana', 'Shymkent', 'Aktau', 'Atyrau'])[(g-1)%5+1], 'Main Street ' || g, '+7701000' || LPAD(g::TEXT, 4, '0')
FROM generate_series(1, 10) AS g;

INSERT INTO car_brands (
    brand_name, country, founded_year
)
VALUES
    ('Toyota','Japan',1937),
    ('Hyundai','South Korea',1967),
    ('Kia','South Korea',1944),
    ('BMW','Germany',1916),
    ('Mercedes-Benz','Germany',1926),
    ('Audi','Germany',1909),
    ('Lexus','Japan',1989),
    ('Nissan','Japan',1933),
    ('Ford','USA',1903),
    ('Chevrolet','USA',1911),
    ('Honda','Japan',1948),
    ('Volkswagen','Germany',1937),
    ('Changan','China',1862),
    ('Geely','China',1986),
    ('Zeekr','China',2021);

INSERT INTO car_categories (
    category_name, description, daily_base_price, deposit_amount, max_passengers
)
VALUES
    ('Economy','Affordable cars',12000,30000,5),
    ('Comfort','Comfortable cars',18000,50000,5),
    ('Business','Business class',30000,80000,5),
    ('Premium','Premium cars',45000,100000,5),
    ('SUV','Sport utility vehicles',35000,80000,7),
    ('Minivan','Family vehicles',40000,90000,8),
    ('Electric','Electric vehicles',35000,70000,5),
    ('Hybrid','Hybrid vehicles',25000,60000,5),
    ('Sport','Sports vehicles',60000,150000,4),
    ('Luxury','Luxury vehicles',80000,200000,5);

INSERT INTO employees (
    branch_id, first_name, last_name, position, email, salary, hire_date
)
SELECT (g-1)%10+1, (ARRAY['Arman','Dias','Aruzhan','Aigerim','Nursultan'])[(g-1)%5+1], 'Employee ' || g, (ARRAY['Manager','Administrator','Mechanic','Consultant','Accountant'])[(g-1)%5+1], 'employee' || g || '@example.com', 200000 + (g%10)*25000, DATE '2022-01-01' + g*10
FROM generate_series(1,50) AS g;

INSERT INTO customers (
    first_name, last_name, phone, email, license_number, birth_date, registration_date
)
SELECT (ARRAY['Nurtas','Alikhan','Askar','Amina','Dana','Miras','Aruzhan','Dias'])[(g-1)%8+1], 'Customer ' || g, '+7702000' || LPAD(g::TEXT,4,'0'), 'customer' || g || '@example.com', 'DL' || LPAD(g::TEXT,8,'0'), DATE '1970-01-01' + (g*47%13000), DATE '2024-01-01' + g
FROM generate_series(1,250) AS g;

INSERT INTO cars (
    brand_id, category_id, branch_id, model, manufacture_year, license_plate, vin, mileage_km, status
)
SELECT (g-1)%15+1, (g-1)%10+1, (g-1)%10+1, (ARRAY['Camry','Sonata','K5','X5','E-Class','A6','RX350','Teana', 'Explorer','Malibu','Accord','Passat','CS75','Monjaro','001'])[(g-1)%15+1], 2018 + g%8, 'KZ' || LPAD(g::TEXT,6,'0'), 'VIN' || LPAD(g::TEXT,14,'0'), 10000 + g*350, CASE WHEN g%10=0 THEN 'maintenance' ELSE 'available' END
FROM generate_series(1,150) AS g;

INSERT INTO reservations (
    customer_id, car_id, pickup_branch_id, start_date, end_date, status, created_at
)
SELECT (g-1)%250+1, c.car_id, c.branch_id, DATE '2025-01-01' + ((g-1)/150)*30 + (g-1)%20, DATE '2025-01-01' + ((g-1)/150)*30 + (g-1)%20 + 1 + g%7, 'completed', TIMESTAMP '2024-12-01 12:00:00'
FROM generate_series(1,600) AS g
JOIN cars c ON c.car_id=(g-1)%150+1;

INSERT INTO rentals (
    customer_id, employee_id, reservation_id, rental_date, planned_return_date, actual_return_date, total_amount, status
)
SELECT r.customer_id,r.pickup_branch_id,r.reservation_id, r.start_date,r.end_date,r.end_date,0,'completed'
FROM reservations r
ORDER BY r.reservation_id;

INSERT INTO rental_details (
    rental_id, car_id, daily_rate, rental_days, discount_percent, subtotal
)
SELECT r.rental_id,c.car_id,cc.daily_base_price, r.planned_return_date-r.rental_date, CASE WHEN r.rental_id%5=0 THEN 10 ELSE 0 END, cc.daily_base_price*(r.planned_return_date-r.rental_date) * CASE WHEN r.rental_id%5=0 THEN 0.9 ELSE 1 END
FROM rentals r
JOIN reservations res ON r.reservation_id=res.reservation_id
JOIN cars c ON res.car_id=c.car_id
JOIN car_categories cc ON c.category_id=cc.category_id;

UPDATE rentals r
SET total_amount=( SELECT SUM(rd.subtotal) FROM rental_details rd WHERE rd.rental_id=r.rental_id );

INSERT INTO payments (
    rental_id, payment_date, amount, payment_method, payment_status, transaction_reference
)
SELECT rental_id,rental_date::timestamp,total_amount, (ARRAY['cash','card','transfer'])[(rental_id-1)%3+1], 'paid','TXN' || LPAD(rental_id::TEXT,8,'0')
FROM rentals;

INSERT INTO insurance (
    car_id, provider_name, policy_number, start_date, end_date, insurance_cost, coverage_type
)
SELECT car_id, (ARRAY['Halyk Insurance','Freedom Insurance','Eurasia'])[(car_id-1)%3+1], 'POL' || LPAD(car_id::TEXT,8,'0'), DATE '2025-01-01',DATE '2025-12-31', 50000 + car_id*500, CASE WHEN car_id%2=0 THEN 'CASCO' ELSE 'Standard' END
FROM cars;

INSERT INTO maintenance (
    car_id, service_date, service_type, description, cost, mileage_km, next_service_date
)
SELECT (g-1)%150+1, DATE '2025-01-01'+g, (ARRAY['Oil change','Diagnostics','Tire replacement','Brake service'])[(g-1)%4+1], 'Scheduled maintenance',10000+(g%15)*5000, 10000+g*500,DATE '2025-01-01'+g+180
FROM generate_series(1,200) AS g;

INSERT INTO repairs (
    car_id, repair_date, problem_description, repair_description, repair_cost, service_center, repair_status
)
SELECT (g-1)%150+1,DATE '2025-01-01'+g*2, (ARRAY['Engine problem','Brake problem','Electrical fault','Body damage'])[(g-1)%4+1], 'Vehicle repair',20000+(g%20)*10000, 'Royal Service Center','completed'
FROM generate_series(1,100) AS g;

INSERT INTO fines (
    rental_id, car_id, fine_date, fine_type, description, amount, is_paid
)
SELECT rd.rental_id,rd.car_id,r.actual_return_date, (ARRAY['Speeding','Parking violation','Traffic violation'])[(rd.rental_id-1)%3+1], 'Traffic rules violation',5000+(rd.rental_id%10)*3000, rd.rental_id%3<>0
FROM rental_details rd
JOIN rentals r ON rd.rental_id=r.rental_id
WHERE rd.rental_id<=100;

INSERT INTO car_returns (
    rental_id, employee_id, return_date, mileage_after, fuel_level_percent, damage_found, damage_description, additional_charge
)
SELECT r.rental_id,r.employee_id,r.actual_return_date::timestamp, c.mileage_km+rd.rental_days*150, 50+r.rental_id%51, r.rental_id%10=0, CASE WHEN r.rental_id%10=0 THEN 'Minor scratches' ELSE NULL END, CASE WHEN r.rental_id%10=0 THEN 15000 ELSE 0 END
FROM rentals r
JOIN rental_details rd ON r.rental_id=rd.rental_id
JOIN cars c ON rd.car_id=c.car_id;


-- ===========================================================================
-- 4. ЖАЗБАЛАР САНЫН ТЕКСЕРУ
-- ===========================================================================

SELECT *
FROM ( SELECT 'branches' AS table_name, COUNT(*) AS row_count FROM branches UNION ALL SELECT 'employees',COUNT(*) FROM employees UNION ALL SELECT 'customers',COUNT(*) FROM customers UNION ALL SELECT 'car_brands',COUNT(*) FROM car_brands UNION ALL SELECT 'car_categories',COUNT(*) FROM car_categories UNION ALL SELECT 'cars',COUNT(*) FROM cars UNION ALL SELECT 'reservations',COUNT(*) FROM reservations UNION ALL SELECT 'rentals',COUNT(*) FROM rentals UNION ALL SELECT 'rental_details',COUNT(*) FROM rental_details UNION ALL SELECT 'payments',COUNT(*) FROM payments UNION ALL SELECT 'insurance',COUNT(*) FROM insurance UNION ALL SELECT 'maintenance',COUNT(*) FROM maintenance UNION ALL SELECT 'repairs',COUNT(*) FROM repairs UNION ALL SELECT 'fines',COUNT(*) FROM fines UNION ALL SELECT 'car_returns',COUNT(*) FROM car_returns ) t
ORDER BY table_name;


-- ===========================================================================
-- 5. ДЕРЕКТЕРДІ ТАҢДАУ ЖӘНЕ СҮЗУ
-- ===========================================================================

SELECT car_id,model,status
FROM cars
WHERE status='available'
ORDER BY car_id
LIMIT 15;

SELECT car_id,model,manufacture_year
FROM cars
WHERE manufacture_year>=2022 AND status='available'
ORDER BY manufacture_year DESC
LIMIT 20;

SELECT car_id,model,brand_id
FROM cars
WHERE brand_id=1 OR brand_id=2;

SELECT car_id,model,status
FROM cars
WHERE NOT status='maintenance'
LIMIT 20;

SELECT payment_id,amount
FROM payments
WHERE amount BETWEEN 50000 AND 200000
ORDER BY amount DESC
LIMIT 20;

SELECT car_id,branch_id,model
FROM cars
WHERE branch_id IN(1,3,5)
LIMIT 20;

SELECT customer_id,first_name,last_name
FROM customers
WHERE first_name LIKE 'A%'
LIMIT 20;

SELECT DISTINCT model,manufacture_year
FROM cars
ORDER BY manufacture_year DESC,model
LIMIT 10;


-- ===========================================================================
-- 6. АГРЕГАТТЫК ФУНКЦИЯЛАР
-- ===========================================================================

SELECT COUNT(*) AS total_customers
FROM customers;

SELECT SUM(amount) AS total_revenue_kzt
FROM payments
WHERE payment_status='paid';

SELECT ROUND(AVG(total_amount),2) AS average_rental_kzt
FROM rentals;

SELECT MIN(daily_base_price) AS min_daily_price_kzt
FROM car_categories;

SELECT MAX(amount) AS max_payment_kzt
FROM payments;


-- ===========================================================================
-- 7. ДЕРЕКТЕРДІ ТОПТАСТЫРУ (5)
-- ===========================================================================

SELECT branch_id,COUNT(*) AS car_count
FROM cars
GROUP BY branch_id
ORDER BY car_count DESC;

SELECT payment_method,SUM(amount) AS revenue_kzt
FROM payments
WHERE payment_status='paid'
GROUP BY payment_method
ORDER BY revenue_kzt DESC;

SELECT DATE_TRUNC('month',payment_date)::date AS month,SUM(amount) AS revenue_kzt
FROM payments
WHERE payment_status='paid'
GROUP BY DATE_TRUNC('month',payment_date)
ORDER BY month;

SELECT model,COUNT(*) AS car_count
FROM cars
GROUP BY model
ORDER BY car_count DESC;

SELECT service_type,SUM(cost) AS total_cost_kzt
FROM maintenance
GROUP BY service_type
ORDER BY total_cost_kzt DESC;


-- ===========================================================================
-- 8. ТОПТАСТЫРЫЛГАН ДЕРЕКТЕРДІ СҮЗУ(5)
-- ===========================================================================

SELECT customer_id,COUNT(*) AS rental_count
FROM rentals
GROUP BY customer_id
HAVING COUNT(*)>=3
ORDER BY rental_count DESC
LIMIT 20;

SELECT payment_method,SUM(amount) AS revenue_kzt
FROM payments
WHERE payment_status='paid'
GROUP BY payment_method
HAVING SUM(amount)>1000000;

SELECT branch_id,COUNT(*) AS car_count
FROM cars
GROUP BY branch_id
HAVING COUNT(*)>=10;

SELECT problem_description,ROUND(AVG(repair_cost),2) AS avg_cost_kzt
FROM repairs
GROUP BY problem_description
HAVING AVG(repair_cost)>50000;

SELECT rental_id,SUM(amount) AS unpaid_kzt
FROM fines
WHERE is_paid=FALSE
GROUP BY rental_id
HAVING SUM(amount)>10000;


-- ===========================================================================
-- 9. КЕСТЕЛЕРДІ БІРІКТІРУ
-- ===========================================================================

SELECT c.car_id,b.brand_name,c.model,c.manufacture_year
FROM cars c
INNER JOIN car_brands b ON c.brand_id=b.brand_id
LIMIT 20;

SELECT c.customer_id,c.first_name,c.last_name,r.rental_id
FROM customers c
LEFT JOIN rentals r ON c.customer_id=r.customer_id
LIMIT 20;

SELECT b.branch_name,e.first_name,e.position
FROM employees e
RIGHT JOIN branches b ON e.branch_id=b.branch_id
LIMIT 20;

SELECT c.car_id,c.model,r.repair_id,r.repair_cost
FROM cars c
FULL OUTER JOIN repairs r ON c.car_id=r.car_id
LIMIT 20;

SELECT c.first_name,c.last_name,r.rental_id,p.amount,p.payment_method
FROM customers c
JOIN rentals r ON c.customer_id=r.customer_id
JOIN payments p ON r.rental_id=p.rental_id
LIMIT 20;

SELECT b.brand_name,c.model,COUNT(DISTINCT r.rental_id) AS rental_count, SUM(rd.subtotal) AS revenue_kzt
FROM car_brands b
JOIN cars c ON b.brand_id=c.brand_id
JOIN rental_details rd ON c.car_id=rd.car_id
JOIN rentals r ON rd.rental_id=r.rental_id
WHERE r.status='completed'
GROUP BY b.brand_name,c.model
ORDER BY revenue_kzt DESC
LIMIT 10;

SELECT c.model,c.license_plate,i.provider_name,i.policy_number,i.end_date
FROM cars c
LEFT JOIN insurance i ON c.car_id=i.car_id
LIMIT 20;

SELECT c.model,c.license_plate,r.rental_id,cr.damage_found, cr.damage_description,cr.additional_charge
FROM car_returns cr
JOIN rentals r ON cr.rental_id=r.rental_id
JOIN rental_details rd ON r.rental_id=rd.rental_id
JOIN cars c ON rd.car_id=c.car_id
WHERE cr.damage_found=TRUE
LIMIT 20;


-- ===========================================================================
-- 10.  ШАРТТЫ ОПЕРАТОРЛАР (4)
-- ===========================================================================

SELECT model,manufacture_year, CASE WHEN manufacture_year>=2024 THEN 'New' WHEN manufacture_year>=2020 THEN 'Modern' ELSE 'Old' END AS car_age_group
FROM cars
LIMIT 20;

SELECT customer_id,SUM(total_amount) AS spent_kzt, CASE WHEN SUM(total_amount)>=500000 THEN 'VIP' WHEN SUM(total_amount)>=200000 THEN 'Regular' ELSE 'Standard' END AS customer_segment
FROM rentals
GROUP BY customer_id
LIMIT 20;

SELECT payment_id,amount, CASE WHEN payment_status='paid' THEN 'Төленген' WHEN payment_status='pending' THEN 'Күтуде' WHEN payment_status='refunded' THEN 'Қайтарылған' ELSE 'Белгісіз' END AS status_kz
FROM payments
LIMIT 20;

SELECT first_name,position,salary, CASE WHEN position='Manager' THEN salary*0.20 WHEN position='Mechanic' THEN salary*0.15 ELSE salary*0.10 END AS suggested_bonus
FROM employees
LIMIT 20;


-- ===========================================================================
-- 11. БИЗНЕС ТАЛДАУ (10)
-- ===========================================================================

WITH calendar AS ( SELECT c.car_id,c.model,d.day::date AS day FROM cars c CROSS JOIN generate_series(DATE '2025-01-01',DATE '2025-04-30',INTERVAL '1 day') d(day) ), utilization AS ( SELECT cal.car_id,cal.model, COUNT(*) FILTER (WHERE EXISTS ( SELECT 1 FROM rental_details rd JOIN rentals r ON r.rental_id=rd.rental_id WHERE rd.car_id=cal.car_id AND r.status='completed' AND cal.day>=r.rental_date AND cal.day<r.actual_return_date )) AS rented_days FROM calendar cal GROUP BY cal.car_id,cal.model ) SELECT car_id,model,rented_days,120-rented_days AS non_rented_days FROM utilization ORDER BY non_rented_days DESC,car_id LIMIT 20;

WITH rental_days AS ( SELECT c.car_id,c.model, COUNT(*) FILTER (WHERE EXISTS ( SELECT 1 FROM rental_details rd JOIN rentals r ON r.rental_id=rd.rental_id WHERE rd.car_id=c.car_id AND r.status='completed' AND d.day::date>=r.rental_date AND d.day::date<r.actual_return_date )) AS used_days FROM cars c CROSS JOIN generate_series(DATE '2025-01-01',DATE '2025-04-30',INTERVAL '1 day') d(day) GROUP BY c.car_id,c.model ) SELECT car_id,model,used_days,ROUND(100.0*used_days/120,2) AS utilization_percent FROM rental_days ORDER BY utilization_percent DESC,car_id LIMIT 20;

SELECT c.model,SUM(r.repair_cost) AS repair_cost_kzt
FROM cars c
JOIN repairs r ON c.car_id=r.car_id
GROUP BY c.model
ORDER BY repair_cost_kzt DESC;

SELECT c.model,SUM(m.cost) AS maintenance_cost_kzt
FROM cars c
JOIN maintenance m ON c.car_id=m.car_id
GROUP BY c.model
ORDER BY maintenance_cost_kzt DESC;

WITH revenue AS (SELECT car_id,SUM(subtotal) AS income FROM rental_details GROUP BY car_id), repair_expenses AS (SELECT car_id,SUM(repair_cost) AS cost FROM repairs GROUP BY car_id), maintenance_expenses AS (SELECT car_id,SUM(cost) AS cost FROM maintenance GROUP BY car_id), insurance_expenses AS (SELECT car_id,SUM(insurance_cost) AS cost FROM insurance GROUP BY car_id) SELECT c.car_id,c.model,COALESCE(rv.income,0) AS revenue_kzt, COALESCE(re.cost,0) AS repairs_kzt,COALESCE(me.cost,0) AS maintenance_kzt, COALESCE(ie.cost,0) AS insurance_kzt, COALESCE(rv.income,0)-COALESCE(re.cost,0)-COALESCE(me.cost,0)-COALESCE(ie.cost,0) AS estimated_contribution_kzt FROM cars c LEFT JOIN revenue rv ON c.car_id=rv.car_id LEFT JOIN repair_expenses re ON c.car_id=re.car_id LEFT JOIN maintenance_expenses me ON c.car_id=me.car_id LEFT JOIN insurance_expenses ie ON c.car_id=ie.car_id ORDER BY estimated_contribution_kzt DESC LIMIT 20;

SELECT c.customer_id,c.first_name,c.last_name,COUNT(r.rental_id) AS rentals_count, SUM(r.total_amount) AS spent_kzt
FROM customers c
JOIN rentals r ON c.customer_id=r.customer_id
GROUP BY c.customer_id,c.first_name,c.last_name
ORDER BY spent_kzt DESC
LIMIT 10;

SELECT b.branch_name,b.city,SUM(rd.subtotal) AS revenue_kzt
FROM branches b
JOIN reservations res ON b.branch_id=res.pickup_branch_id
JOIN rentals r ON res.reservation_id=r.reservation_id
JOIN rental_details rd ON r.rental_id=rd.rental_id
GROUP BY b.branch_id,b.branch_name,b.city
ORDER BY revenue_kzt DESC;

SELECT COUNT(*) AS unpaid_count,COALESCE(SUM(amount),0) AS unpaid_total_kzt
FROM fines
WHERE is_paid=FALSE;

SELECT provider_name,COUNT(*) AS policy_count,SUM(insurance_cost) AS costs_kzt
FROM insurance
GROUP BY provider_name
ORDER BY costs_kzt DESC;

SELECT cc.category_name,COUNT(rd.rental_detail_id) AS rental_count, SUM(rd.rental_days) AS days_rented,SUM(rd.subtotal) AS revenue_kzt
FROM car_categories cc
JOIN cars c ON cc.category_id=c.category_id
JOIN rental_details rd ON c.car_id=rd.car_id
GROUP BY cc.category_id,cc.category_name
ORDER BY days_rented DESC;


-- ===========================================================================
-- 12. ДЕРЕКТЕР МЕН КЕСТЕЛЕРДІ ӨЗГЕРТУ ЖӘНЕ ӨШІРУ
-- ===========================================================================

UPDATE cars
SET status='available'
WHERE car_id=10
RETURNING car_id,model,status;

UPDATE employees
SET salary=ROUND(salary*1.10,2)
WHERE position='Manager'
RETURNING employee_id,position,salary;

SAVEPOINT before_delete_demo;

DELETE
FROM fines
WHERE fine_id=1
RETURNING fine_id,rental_id,amount;

ROLLBACK TO SAVEPOINT before_delete_demo;

RELEASE SAVEPOINT before_delete_demo;

ALTER TABLE customers ADD COLUMN IF NOT EXISTS loyalty_points INT DEFAULT 0 CHECK (loyalty_points>=0);

ALTER TABLE cars ALTER COLUMN model TYPE VARCHAR(150);

CREATE TABLE IF NOT EXISTS sql_drop_demo (
    id INT PRIMARY KEY,
    note TEXT
);

DROP TABLE sql_drop_demo;


-- ===========================================================================
-- 13. СОНҒЫ ТЕКСЕРУ
-- ===========================================================================

SELECT *
FROM ( SELECT 'branches' AS table_name, COUNT(*) AS row_count FROM branches UNION ALL SELECT 'employees',COUNT(*) FROM employees UNION ALL SELECT 'customers',COUNT(*) FROM customers UNION ALL SELECT 'car_brands',COUNT(*) FROM car_brands UNION ALL SELECT 'car_categories',COUNT(*) FROM car_categories UNION ALL SELECT 'cars',COUNT(*) FROM cars UNION ALL SELECT 'reservations',COUNT(*) FROM reservations UNION ALL SELECT 'rentals',COUNT(*) FROM rentals UNION ALL SELECT 'rental_details',COUNT(*) FROM rental_details UNION ALL SELECT 'payments',COUNT(*) FROM payments UNION ALL SELECT 'insurance',COUNT(*) FROM insurance UNION ALL SELECT 'maintenance',COUNT(*) FROM maintenance UNION ALL SELECT 'repairs',COUNT(*) FROM repairs UNION ALL SELECT 'fines',COUNT(*) FROM fines UNION ALL SELECT 'car_returns',COUNT(*) FROM car_returns ) t
ORDER BY table_name;

COMMIT;
