
-- Task 1: Database Schema
	-- Design tables for all entities above
	-- Include primary keys, foreign keys, and relationships (one-to-many, many-to-many)
	-- Add constraints and indexes where necessary

CREATE SCHEMA IF NOT EXISTS "public";

-- 1. USERS (Customers & Delivery Agents)
CREATE TABLE "public"."users" (
    "user_id" INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "full_name" VARCHAR(120) NOT NULL,
    "email" VARCHAR(255) NOT NULL UNIQUE,
    "phone_number" VARCHAR(20) NOT NULL UNIQUE,
    "user_type" VARCHAR(20) NOT NULL CHECK ("user_type" IN ('customer', 'delivery_agent')),
    "address" TEXT NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT TRUE,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. RESTAURANTS
CREATE TABLE "public"."restaurants" (
    "restaurant_id" INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "name" VARCHAR(150) NOT NULL,
    "address" TEXT NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT TRUE,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. MENU ITEMS
CREATE TABLE "public"."menu_items" (
    "menu_item_id" INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "restaurant_id" INT NOT NULL,
    "name" VARCHAR(150) NOT NULL,
    "price" NUMERIC(10, 2) NOT NULL CHECK ("price" >= 0),
    "category" VARCHAR(60) NOT NULL,
    "is_available" BOOLEAN NOT NULL DEFAULT TRUE,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. ORDERS
CREATE TABLE "public"."orders" (
    "order_id" BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "customer_id" INT NOT NULL,
    "restaurant_id" INT NOT NULL,
    "status" VARCHAR(30) NOT NULL CHECK (
        "status" IN ('placed', 'accepted', 'preparing', 'picked_up', 'delivered', 'cancelled')
    ),
    "payment_method" VARCHAR(30) NOT NULL CHECK (
        "payment_method" IN ('cash', 'card', 'mobile_wallet')
    ),
    "delivery_instructions" TEXT,
    "placed_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "accepted_at" TIMESTAMPTZ,
    "delivered_at" TIMESTAMPTZ,
    "cancelled_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK ("accepted_at" IS NULL OR "accepted_at" >= "placed_at"),
    CHECK ("delivered_at" IS NULL OR "delivered_at" >= "placed_at"),
    CHECK ("cancelled_at" IS NULL OR "cancelled_at" >= "placed_at")
);

-- 5. ORDER ITEMS
CREATE TABLE "public"."order_items" (
    "order_item_id" BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "order_id" BIGINT NOT NULL,
    "menu_item_id" INT NOT NULL,
    "quantity" INT NOT NULL CHECK ("quantity" > 0),
    "price_at_purchase" NUMERIC(10, 2) NOT NULL CHECK ("price_at_purchase" >= 0),
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE ("order_id", "menu_item_id")
);

-- 6. DELIVERY ASSIGNMENTS
CREATE TABLE "public"."delivery_assignments" (
    "assignment_id" INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "order_id" BIGINT NOT NULL UNIQUE,
    "agent_id" INT NOT NULL,
    "status" VARCHAR(30) NOT NULL CHECK (
        "status" IN ('assigned', 'picked_up', 'delivered', 'failed')
    ),
    "assigned_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "pickup_time" TIMESTAMPTZ,
    "expected_drop_time" TIMESTAMPTZ NOT NULL,
    "drop_time" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK ("expected_drop_time" >= "assigned_at"),
    CHECK ("drop_time" IS NULL OR "drop_time" >= "assigned_at")
);

-- 7. REVIEWS
CREATE TABLE "public"."reviews" (
    "review_id" INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "order_id" BIGINT,
    "reviewer_id" INT NOT NULL,
    "restaurant_id" INT,
    "delivery_agent_id" INT,
    "rating" SMALLINT NOT NULL CHECK ("rating" BETWEEN 1 AND 5),
    "comment" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK ("restaurant_id" IS NOT NULL OR "delivery_agent_id" IS NOT NULL)
);

-- 8. ORDER STATUS LOGS
CREATE TABLE "public"."order_status_logs" (
    "log_id" BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "order_id" BIGINT NOT NULL,
    "status" VARCHAR(30) NOT NULL CHECK (
        "status" IN ('placed', 'accepted', 'preparing', 'picked_up', 'delivered', 'cancelled')
    ),
    "changed_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- INDEXES
CREATE INDEX "idx_menu_items_restaurant" ON "public"."menu_items" ("restaurant_id");
CREATE INDEX "idx_orders_customer_restaurant_placed" ON "public"."orders" ("customer_id", "restaurant_id", "placed_at");
CREATE INDEX "idx_orders_restaurant_placed" ON "public"."orders" ("restaurant_id", "placed_at");
CREATE INDEX "idx_order_items_order_menu_item" ON "public"."order_items" ("order_id", "menu_item_id");
CREATE INDEX "idx_delivery_assignments_agent_drop" ON "public"."delivery_assignments" ("agent_id", "drop_time");
CREATE INDEX "idx_reviews_restaurant_created" ON "public"."reviews" ("restaurant_id", "created_at");
CREATE INDEX "idx_reviews_agent_created" ON "public"."reviews" ("delivery_agent_id", "created_at");
CREATE INDEX "idx_status_logs_order_changed" ON "public"."order_status_logs" ("order_id", "changed_at");

-- FOREIGN KEY CONSTRAINTS
ALTER TABLE "public"."menu_items"
    ADD CONSTRAINT "fk_menu_items_restaurant_id"
    FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants" ("restaurant_id") ON DELETE CASCADE;

ALTER TABLE "public"."orders"
    ADD CONSTRAINT "fk_orders_customer_id"
    FOREIGN KEY ("customer_id") REFERENCES "public"."users" ("user_id") ON DELETE RESTRICT;

ALTER TABLE "public"."orders"
    ADD CONSTRAINT "fk_orders_restaurant_id"
    FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants" ("restaurant_id") ON DELETE RESTRICT;

ALTER TABLE "public"."order_items"
    ADD CONSTRAINT "fk_order_items_order_id"
    FOREIGN KEY ("order_id") REFERENCES "public"."orders" ("order_id") ON DELETE CASCADE;

ALTER TABLE "public"."order_items"
    ADD CONSTRAINT "fk_order_items_menu_item_id"
    FOREIGN KEY ("menu_item_id") REFERENCES "public"."menu_items" ("menu_item_id") ON DELETE RESTRICT;

ALTER TABLE "public"."delivery_assignments"
    ADD CONSTRAINT "fk_delivery_assignments_order_id"
    FOREIGN KEY ("order_id") REFERENCES "public"."orders" ("order_id") ON DELETE CASCADE;

ALTER TABLE "public"."delivery_assignments"
    ADD CONSTRAINT "fk_delivery_assignments_agent_id"
    FOREIGN KEY ("agent_id") REFERENCES "public"."users" ("user_id") ON DELETE RESTRICT;

ALTER TABLE "public"."reviews"
    ADD CONSTRAINT "fk_reviews_order_id"
    FOREIGN KEY ("order_id") REFERENCES "public"."orders" ("order_id") ON DELETE SET NULL;

ALTER TABLE "public"."reviews"
    ADD CONSTRAINT "fk_reviews_reviewer_id"
    FOREIGN KEY ("reviewer_id") REFERENCES "public"."users" ("user_id") ON DELETE RESTRICT;

ALTER TABLE "public"."reviews"
    ADD CONSTRAINT "fk_reviews_restaurant_id"
    FOREIGN KEY ("restaurant_id") REFERENCES "public"."restaurants" ("restaurant_id") ON DELETE SET NULL;

ALTER TABLE "public"."reviews"
    ADD CONSTRAINT "fk_reviews_delivery_agent_id"
    FOREIGN KEY ("delivery_agent_id") REFERENCES "public"."users" ("user_id") ON DELETE SET NULL;

ALTER TABLE "public"."order_status_logs"
    ADD CONSTRAINT "fk_order_status_logs_order_id"
    FOREIGN KEY ("order_id") REFERENCES "public"."orders" ("order_id") ON DELETE CASCADE;







-- Task 2: Seed Data
	-- 10 Users (customers + delivery agents)
	-- 5 Restaurants
	-- 20 Menu Items
	-- 30 Orders
	-- 60 Order Items
	-- 15 Delivery Assignments
	-- 20 Reviews
	-- Audit logs for order status changes

BEGIN;

-- 1. USERS (10 total: 6 customers [1..6], 4 delivery_agents [7..10])
INSERT INTO "public"."users" (
    "full_name", "email", "phone_number", "user_type", "address", "is_active", "created_at", "updated_at"
) VALUES
    ('Nadia Rahman', 'nadia.rahman@example.com', '+8801711000001', 'customer', 'House 12, Road 5, Dhanmondi, Dhaka', TRUE, NOW() - INTERVAL '90 days', NOW() - INTERVAL '1 day'),
    ('Tanvir Ahmed', 'tanvir.ahmed@example.com', '+8801711000002', 'customer', 'Apt 4B, Block C, Banani, Dhaka', TRUE, NOW() - INTERVAL '85 days', NOW() - INTERVAL '2 days'),
    ('Farhana Islam', 'farhana.islam@example.com', '+8801711000003', 'customer', 'House 28, Road 9, Uttara Sector 7, Dhaka', TRUE, NOW() - INTERVAL '75 days', NOW() - INTERVAL '3 days'),
    ('Mahmud Hasan', 'mahmud.hasan@example.com', '+8801711000004', 'customer', 'Road 14, Mirpur DOHS, Dhaka', TRUE, NOW() - INTERVAL '60 days', NOW() - INTERVAL '4 days'),
    ('Sabrina Chowdhury', 'sabrina.c@example.com', '+8801711000005', 'customer', 'House 7, Gulshan Avenue, Dhaka', TRUE, NOW() - INTERVAL '50 days', NOW() - INTERVAL '5 days'),
    ('Arifur Rahman', 'arifur.rahman@example.com', '+8801711000006', 'customer', '19/A Elephant Road, Dhaka', TRUE, NOW() - INTERVAL '45 days', NOW() - INTERVAL '6 days'),
    ('Rakibul Karim', 'rakibul.rider@example.com', '+8801811000007', 'delivery_agent', 'Mohammadpur Housing Society, Dhaka', TRUE, NOW() - INTERVAL '120 days', NOW() - INTERVAL '1 hour'),
    ('Sajib Mia', 'sajib.rider@example.com', '+8801811000008', 'delivery_agent', 'Rampura Main Road, Dhaka', TRUE, NOW() - INTERVAL '110 days', NOW() - INTERVAL '2 hours'),
    ('Mehedi Hasan', 'mehedi.rider@example.com', '+8801811000009', 'delivery_agent', 'Jatrabari Bus Stand, Dhaka', TRUE, NOW() - INTERVAL '95 days', NOW() - INTERVAL '3 hours'),
    ('Imran Hossain', 'imran.rider@example.com', '+8801811000010', 'delivery_agent', 'Khilgaon Taltola, Dhaka', TRUE, NOW() - INTERVAL '80 days', NOW() - INTERVAL '4 hours');

-- 2. RESTAURANTS (5 total: 1..5)
INSERT INTO "public"."restaurants" (
    "name", "address", "is_active", "created_at", "updated_at"
) VALUES
    ('Burger & Grill House', 'Road 27, Dhanmondi, Dhaka', TRUE, NOW() - INTERVAL '150 days', NOW() - INTERVAL '2 days'),
    ('Kacchi Bhai Kitchen', 'Kemal Ataturk Ave, Banani, Dhaka', TRUE, NOW() - INTERVAL '140 days', NOW() - INTERVAL '3 days'),
    ('Wok & Noodle Bar', 'Sonargaon Janapath, Uttara, Dhaka', TRUE, NOW() - INTERVAL '130 days', NOW() - INTERVAL '5 days'),
    ('Spice Route Express', 'Mirpur Road, Shyamoli, Dhaka', TRUE, NOW() - INTERVAL '125 days', NOW() - INTERVAL '1 day'),
    ('Green Leaf Bowls', 'Baily Road, Ramna, Dhaka', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '10 days');

-- 3. MENU ITEMS (20 total: 4 per restaurant, IDs 1..20)
INSERT INTO "public"."menu_items" (
    "restaurant_id", "name", "price", "category", "is_available", "created_at", "updated_at"
) VALUES
    -- Restaurant 1 (items 1..4)
    (1, 'Smoky Double Beef Burger', 420.00, 'Burgers', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '5 days'),
    (1, 'Crispy Chicken Burger', 340.00, 'Burgers', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '5 days'),
    (1, 'Peri-Peri Loaded Fries', 210.00, 'Sides', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '5 days'),
    (1, 'Classic Cold Coffee', 160.00, 'Beverages', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '5 days'),
    -- Restaurant 2 (items 5..8)
    (2, 'Basmati Kacchi Platter', 550.00, 'Biryani', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '4 days'),
    (2, 'Chicken Roast Piece', 180.00, 'Mains', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '4 days'),
    (2, 'Jali Kebab (2 pcs)', 140.00, 'Starters', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '4 days'),
    (2, 'Borhani Glass', 90.00, 'Beverages', TRUE, NOW() - INTERVAL '100 days', NOW() - INTERVAL '4 days'),
    -- Restaurant 3 (items 9..12)
    (3, 'Pad Thai Chicken Noodles', 390.00, 'Noodles', TRUE, NOW() - INTERVAL '95 days', NOW() - INTERVAL '3 days'),
    (3, 'Szechuan Beef Fried Rice', 360.00, 'Rice', TRUE, NOW() - INTERVAL '95 days', NOW() - INTERVAL '3 days'),
    (3, 'Crispy Spring Rolls (4 pcs)', 190.00, 'Appetizers', TRUE, NOW() - INTERVAL '95 days', NOW() - INTERVAL '3 days'),
    (3, 'Thai Iced Lemon Tea', 130.00, 'Beverages', TRUE, NOW() - INTERVAL '95 days', NOW() - INTERVAL '3 days'),
    -- Restaurant 4 (items 13..16)
    (4, 'Butter Chicken Bowl', 380.00, 'Curries', TRUE, NOW() - INTERVAL '90 days', NOW() - INTERVAL '2 days'),
    (4, 'Garlic Butter Naan', 75.00, 'Breads', TRUE, NOW() - INTERVAL '90 days', NOW() - INTERVAL '2 days'),
    (4, 'Tandoori Chicken Quarter', 260.00, 'Grills', TRUE, NOW() - INTERVAL '90 days', NOW() - INTERVAL '2 days'),
    (4, 'Mango Lassi', 150.00, 'Beverages', FALSE, NOW() - INTERVAL '90 days', NOW() - INTERVAL '2 days'),
    -- Restaurant 5 (items 17..20)
    (5, 'Avocado Quinoa Bowl', 410.00, 'Healthy Bowls', TRUE, NOW() - INTERVAL '85 days', NOW() - INTERVAL '12 days'),
    (5, 'Grilled Herb Chicken Salad', 370.00, 'Salads', TRUE, NOW() - INTERVAL '85 days', NOW() - INTERVAL '12 days'),
    (5, 'Hummus & Pita Platter', 240.00, 'Appetizers', TRUE, NOW() - INTERVAL '85 days', NOW() - INTERVAL '12 days'),
    (5, 'Mint Cucumber Cooler', 145.00, 'Beverages', TRUE, NOW() - INTERVAL '85 days', NOW() - INTERVAL '12 days');

-- 4. ORDERS (30 total: IDs 1..30)
INSERT INTO "public"."orders" (
    "customer_id", "restaurant_id", "status", "payment_method", "delivery_instructions",
    "placed_at", "accepted_at", "delivered_at", "cancelled_at", "created_at", "updated_at"
) VALUES
    -- Recent & repeat orders by customer 1 at restaurant 1 (4 delivered orders -> Challenge #10)
    (1, 1, 'delivered', 'card', 'Ring doorbell once', NOW() - INTERVAL '1 day 2 hours', NOW() - INTERVAL '1 day 1 hour 55 minutes', NOW() - INTERVAL '1 day 1 hour 20 minutes', NULL, NOW() - INTERVAL '1 day 2 hours', NOW() - INTERVAL '1 day 1 hour 20 minutes'),
    (1, 1, 'delivered', 'mobile_wallet', 'Leave at security desk', NOW() - INTERVAL '2 days 4 hours', NOW() - INTERVAL '2 days 3 hours 55 minutes', NOW() - INTERVAL '2 days 3 hours 0 minutes', NULL, NOW() - INTERVAL '2 days 4 hours', NOW() - INTERVAL '2 days 3 hours 0 minutes'), -- >45m after accepted_at (Challenge #9)
    (1, 1, 'delivered', 'cash', NULL, NOW() - INTERVAL '4 days 3 hours', NOW() - INTERVAL '4 days 2 hours 55 minutes', NOW() - INTERVAL '4 days 2 hours 25 minutes', NULL, NOW() - INTERVAL '4 days 3 hours', NOW() - INTERVAL '4 days 2 hours 25 minutes'),
    (1, 1, 'delivered', 'card', 'Extra napkins please', NOW() - INTERVAL '10 days 2 hours', NOW() - INTERVAL '10 days 1 hour 55 minutes', NOW() - INTERVAL '10 days 1 hour 22 minutes', NULL, NOW() - INTERVAL '10 days 2 hours', NOW() - INTERVAL '10 days 1 hour 22 minutes'),

    -- Customer 2: 4 cancelled orders this year (Challenge #6) + 2 delivered orders
    (2, 2, 'cancelled', 'card', NULL, NOW() - INTERVAL '3 days 1 hour', NULL, NULL, NOW() - INTERVAL '3 days 45 minutes', NOW() - INTERVAL '3 days 1 hour', NOW() - INTERVAL '3 days 45 minutes'),
    (2, 3, 'cancelled', 'mobile_wallet', NULL, NOW() - INTERVAL '9 days 2 hours', NULL, NULL, NOW() - INTERVAL '9 days 1 hour 40 minutes', NOW() - INTERVAL '9 days 2 hours', NOW() - INTERVAL '9 days 1 hour 40 minutes'),
    (2, 4, 'cancelled', 'cash', NULL, NOW() - INTERVAL '18 days 3 hours', NULL, NULL, NOW() - INTERVAL '18 days 2 hours 30 minutes', NOW() - INTERVAL '18 days 3 hours', NOW() - INTERVAL '18 days 2 hours 30 minutes'),
    (2, 2, 'cancelled', 'card', NULL, NOW() - INTERVAL '35 days 2 hours', NULL, NULL, NOW() - INTERVAL '35 days 1 hour 50 minutes', NOW() - INTERVAL '35 days 2 hours', NOW() - INTERVAL '35 days 1 hour 50 minutes'),
    (2, 2, 'delivered', 'mobile_wallet', 'Call on arrival', NOW() - INTERVAL '1 day 5 hours', NOW() - INTERVAL '1 day 4 hours 54 minutes', NOW() - INTERVAL '1 day 4 hours 18 minutes', NULL, NOW() - INTERVAL '1 day 5 hours', NOW() - INTERVAL '1 day 4 hours 18 minutes'),
    (2, 2, 'delivered', 'card', NULL, NOW() - INTERVAL '6 days 3 hours', NOW() - INTERVAL '6 days 2 hours 52 minutes', NOW() - INTERVAL '6 days 2 hours 15 minutes', NULL, NOW() - INTERVAL '6 days 3 hours', NOW() - INTERVAL '6 days 2 hours 15 minutes'),

    -- Customer 3 orders
    (3, 2, 'delivered', 'card', 'No cutlery needed', NOW() - INTERVAL '12 hours', NOW() - INTERVAL '11 hours 55 minutes', NOW() - INTERVAL '11 hours 20 minutes', NULL, NOW() - INTERVAL '12 hours', NOW() - INTERVAL '11 hours 20 minutes'),
    (3, 3, 'delivered', 'mobile_wallet', NULL, NOW() - INTERVAL '2 days 1 hour', NOW() - INTERVAL '2 days 55 minutes', NOW() - INTERVAL '2 days 20 minutes', NULL, NOW() - INTERVAL '2 days 1 hour', NOW() - INTERVAL '2 days 20 minutes'),
    (3, 4, 'delivered', 'cash', 'Call before coming up', NOW() - INTERVAL '3 days 4 hours', NOW() - INTERVAL '3 days 3 hours 50 minutes', NOW() - INTERVAL '3 days 2 hours 50 minutes', NULL, NOW() - INTERVAL '3 days 4 hours', NOW() - INTERVAL '3 days 2 hours 50 minutes'), -- >45m after accepted_at (Challenge #9)
    (3, 3, 'delivered', 'card', NULL, NOW() - INTERVAL '8 days 2 hours', NOW() - INTERVAL '8 days 1 hour 54 minutes', NOW() - INTERVAL '8 days 1 hour 19 minutes', NULL, NOW() - INTERVAL '8 days 2 hours', NOW() - INTERVAL '8 days 1 hour 19 minutes'),
    (3, 3, 'delivered', 'mobile_wallet', NULL, NOW() - INTERVAL '14 days 3 hours', NOW() - INTERVAL '14 days 2 hours 55 minutes', NOW() - INTERVAL '14 days 2 hours 18 minutes', NULL, NOW() - INTERVAL '14 days 3 hours', NOW() - INTERVAL '14 days 2 hours 18 minutes'),

    -- Customer 4 orders
    (4, 4, 'delivered', 'cash', NULL, NOW() - INTERVAL '18 hours', NOW() - INTERVAL '17 hours 53 minutes', NOW() - INTERVAL '17 hours 15 minutes', NULL, NOW() - INTERVAL '18 hours', NOW() - INTERVAL '17 hours 15 minutes'),
    (4, 1, 'delivered', 'card', 'Lift is on the right', NOW() - INTERVAL '3 days 2 hours', NOW() - INTERVAL '3 days 1 hour 55 minutes', NOW() - INTERVAL '3 days 1 hour 22 minutes', NULL, NOW() - INTERVAL '3 days 2 hours', NOW() - INTERVAL '3 days 1 hour 22 minutes'),
    (4, 2, 'delivered', 'mobile_wallet', NULL, NOW() - INTERVAL '5 days 3 hours', NOW() - INTERVAL '5 days 2 hours 55 minutes', NOW() - INTERVAL '5 days 2 hours 20 minutes', NULL, NOW() - INTERVAL '5 days 3 hours', NOW() - INTERVAL '5 days 2 hours 20 minutes'),
    (4, 4, 'delivered', 'cash', NULL, NOW() - INTERVAL '11 days 4 hours', NOW() - INTERVAL '11 days 3 hours 52 minutes', NOW() - INTERVAL '11 days 3 hours 15 minutes', NULL, NOW() - INTERVAL '11 days 4 hours', NOW() - INTERVAL '11 days 3 hours 15 minutes'),
    (4, 1, 'delivered', 'card', NULL, NOW() - INTERVAL '20 days 2 hours', NOW() - INTERVAL '20 days 1 hour 55 minutes', NOW() - INTERVAL '20 days 1 hour 24 minutes', NULL, NOW() - INTERVAL '20 days 2 hours', NOW() - INTERVAL '20 days 1 hour 24 minutes'),

    -- Customer 5 orders
    (5, 2, 'delivered', 'card', 'Gate code #4521', NOW() - INTERVAL '6 hours', NOW() - INTERVAL '5 hours 54 minutes', NOW() - INTERVAL '5 hours 18 minutes', NULL, NOW() - INTERVAL '6 hours', NOW() - INTERVAL '5 hours 18 minutes'),
    (5, 3, 'delivered', 'mobile_wallet', NULL, NOW() - INTERVAL '4 days 1 hour', NOW() - INTERVAL '4 days 55 minutes', NOW() - INTERVAL '4 days 22 minutes', NULL, NOW() - INTERVAL '4 days 1 hour', NOW() - INTERVAL '4 days 22 minutes'),
    (5, 1, 'preparing', 'card', 'Text when outside', NOW() - INTERVAL '25 minutes', NOW() - INTERVAL '20 minutes', NULL, NULL, NOW() - INTERVAL '25 minutes', NOW() - INTERVAL '10 minutes'),
    (5, 2, 'picked_up', 'mobile_wallet', NULL, NOW() - INTERVAL '40 minutes', NOW() - INTERVAL '35 minutes', NULL, NULL, NOW() - INTERVAL '40 minutes', NOW() - INTERVAL '8 minutes'),
    (5, 4, 'cancelled', 'card', NULL, NOW() - INTERVAL '16 days 2 hours', NULL, NULL, NOW() - INTERVAL '16 days 1 hour 35 minutes', NOW() - INTERVAL '16 days 2 hours', NOW() - INTERVAL '16 days 1 hour 35 minutes'),

    -- Customer 6 orders (including older orders for Restaurant 5 -> Challenge #7)
    (6, 3, 'delivered', 'cash', NULL, NOW() - INTERVAL '5 days 2 hours', NOW() - INTERVAL '5 days 1 hour 55 minutes', NOW() - INTERVAL '5 days 1 hour 25 minutes', NULL, NOW() - INTERVAL '5 days 2 hours', NOW() - INTERVAL '5 days 1 hour 25 minutes'),
    (6, 1, 'placed', 'mobile_wallet', 'Fast delivery please', NOW() - INTERVAL '5 minutes', NULL, NULL, NULL, NOW() - INTERVAL '5 minutes', NOW() - INTERVAL '5 minutes'),
    (6, 5, 'delivered', 'card', NULL, NOW() - INTERVAL '12 days 3 hours', NOW() - INTERVAL '12 days 2 hours 54 minutes', NOW() - INTERVAL '12 days 2 hours 18 minutes', NULL, NOW() - INTERVAL '12 days 3 hours', NOW() - INTERVAL '12 days 2 hours 18 minutes'),
    (6, 5, 'delivered', 'mobile_wallet', NULL, NOW() - INTERVAL '19 days 2 hours', NOW() - INTERVAL '19 days 1 hour 55 minutes', NOW() - INTERVAL '19 days 1 hour 20 minutes', NULL, NOW() - INTERVAL '19 days 2 hours', NOW() - INTERVAL '19 days 1 hour 20 minutes'),
    (6, 5, 'delivered', 'cash', NULL, NOW() - INTERVAL '26 days 4 hours', NOW() - INTERVAL '26 days 3 hours 55 minutes', NOW() - INTERVAL '26 days 3 hours 22 minutes', NULL, NOW() - INTERVAL '26 days 4 hours', NOW() - INTERVAL '26 days 3 hours 22 minutes');

-- 5. ORDER ITEMS (60 rows across orders 1..30)
INSERT INTO "public"."order_items" (
    "order_id", "menu_item_id", "quantity", "price_at_purchase", "created_at"
) VALUES
    -- Order 1 (2 items)
    (1, 1, 2, 420.00, NOW() - INTERVAL '1 day 2 hours'),
    (1, 3, 1, 210.00, NOW() - INTERVAL '1 day 2 hours'),
    -- Order 2 (2 items)
    (2, 1, 1, 420.00, NOW() - INTERVAL '2 days 4 hours'),
    (2, 4, 2, 160.00, NOW() - INTERVAL '2 days 4 hours'),
    -- Order 3 (2 items)
    (3, 2, 2, 340.00, NOW() - INTERVAL '4 days 3 hours'),
    (3, 3, 1, 210.00, NOW() - INTERVAL '4 days 3 hours'),
    -- Order 4 (2 items)
    (4, 1, 1, 420.00, NOW() - INTERVAL '10 days 2 hours'),
    (4, 2, 1, 340.00, NOW() - INTERVAL '10 days 2 hours'),
    -- Order 5 (2 items)
    (5, 5, 1, 550.00, NOW() - INTERVAL '3 days 1 hour'),
    (5, 8, 2, 90.00, NOW() - INTERVAL '3 days 1 hour'),
    -- Order 6 (2 items)
    (6, 9, 1, 390.00, NOW() - INTERVAL '9 days 2 hours'),
    (6, 12, 1, 130.00, NOW() - INTERVAL '9 days 2 hours'),
    -- Order 7 (2 items)
    (7, 13, 1, 380.00, NOW() - INTERVAL '18 days 3 hours'),
    (7, 14, 2, 75.00, NOW() - INTERVAL '18 days 3 hours'),
    -- Order 8 (2 items)
    (8, 5, 2, 550.00, NOW() - INTERVAL '35 days 2 hours'),
    (8, 7, 1, 140.00, NOW() - INTERVAL '35 days 2 hours'),
    -- Order 9 (2 items)
    (9, 5, 2, 550.00, NOW() - INTERVAL '1 day 5 hours'),
    (9, 6, 2, 180.00, NOW() - INTERVAL '1 day 5 hours'),
    -- Order 10 (2 items)
    (10, 5, 1, 550.00, NOW() - INTERVAL '6 days 3 hours'),
    (10, 8, 2, 90.00, NOW() - INTERVAL '6 days 3 hours'),
    -- Order 11 (2 items)
    (11, 5, 3, 550.00, NOW() - INTERVAL '12 hours'),
    (11, 7, 2, 140.00, NOW() - INTERVAL '12 hours'),
    -- Order 12 (2 items)
    (12, 9, 2, 390.00, NOW() - INTERVAL '2 days 1 hour'),
    (12, 11, 1, 190.00, NOW() - INTERVAL '2 days 1 hour'),
    -- Order 13 (2 items)
    (13, 13, 2, 380.00, NOW() - INTERVAL '3 days 4 hours'),
    (13, 15, 1, 260.00, NOW() - INTERVAL '3 days 4 hours'),
    -- Order 14 (2 items)
    (14, 10, 2, 360.00, NOW() - INTERVAL '8 days 2 hours'),
    (14, 12, 2, 130.00, NOW() - INTERVAL '8 days 2 hours'),
    -- Order 15 (2 items)
    (15, 9, 1, 390.00, NOW() - INTERVAL '14 days 3 hours'),
    (15, 10, 1, 360.00, NOW() - INTERVAL '14 days 3 hours'),
    -- Order 16 (2 items)
    (16, 13, 1, 380.00, NOW() - INTERVAL '18 hours'),
    (16, 14, 3, 75.00, NOW() - INTERVAL '18 hours'),
    -- Order 17 (2 items)
    (17, 1, 2, 420.00, NOW() - INTERVAL '3 days 2 hours'),
    (17, 4, 1, 160.00, NOW() - INTERVAL '3 days 2 hours'),
    -- Order 18 (2 items)
    (18, 6, 2, 180.00, NOW() - INTERVAL '5 days 3 hours'),
    (18, 8, 2, 90.00, NOW() - INTERVAL '5 days 3 hours'),
    -- Order 19 (2 items)
    (19, 15, 2, 260.00, NOW() - INTERVAL '11 days 4 hours'),
    (19, 14, 2, 75.00, NOW() - INTERVAL '11 days 4 hours'),
    -- Order 20 (2 items)
    (20, 2, 2, 340.00, NOW() - INTERVAL '20 days 2 hours'),
    (20, 3, 1, 210.00, NOW() - INTERVAL '20 days 2 hours'),
    -- Order 21 (2 items)
    (21, 5, 2, 550.00, NOW() - INTERVAL '6 hours'),
    (21, 6, 1, 180.00, NOW() - INTERVAL '6 hours'),
    -- Order 22 (2 items)
    (22, 10, 1, 360.00, NOW() - INTERVAL '4 days 1 hour'),
    (22, 11, 2, 190.00, NOW() - INTERVAL '4 days 1 hour'),
    -- Order 23 (2 items)
    (23, 1, 1, 420.00, NOW() - INTERVAL '25 minutes'),
    (23, 3, 1, 210.00, NOW() - INTERVAL '25 minutes'),
    -- Order 24 (2 items)
    (24, 7, 2, 140.00, NOW() - INTERVAL '40 minutes'),
    (24, 8, 1, 90.00, NOW() - INTERVAL '40 minutes'),
    -- Order 25 (2 items)
    (25, 13, 1, 380.00, NOW() - INTERVAL '16 days 2 hours'),
    (25, 14, 2, 75.00, NOW() - INTERVAL '16 days 2 hours'),
    -- Order 26 (2 items)
    (26, 9, 2, 390.00, NOW() - INTERVAL '5 days 2 hours'),
    (26, 12, 1, 130.00, NOW() - INTERVAL '5 days 2 hours'),
    -- Order 27 (2 items)
    (27, 2, 1, 340.00, NOW() - INTERVAL '5 minutes'),
    (27, 4, 1, 160.00, NOW() - INTERVAL '5 minutes'),
    -- Order 28 (2 items)
    (28, 17, 2, 410.00, NOW() - INTERVAL '12 days 3 hours'),
    (28, 20, 1, 145.00, NOW() - INTERVAL '12 days 3 hours'),
    -- Order 29 (2 items)
    (29, 18, 1, 370.00, NOW() - INTERVAL '19 days 2 hours'),
    (29, 19, 1, 240.00, NOW() - INTERVAL '19 days 2 hours'),
    -- Order 30 (2 items)
    (30, 17, 1, 410.00, NOW() - INTERVAL '26 days 4 hours'),
    (30, 19, 1, 240.00, NOW() - INTERVAL '26 days 4 hours');

-- 6. DELIVERY ASSIGNMENTS (15 rows across orders 1..13, 16, 24)
INSERT INTO "public"."delivery_assignments" (
    "order_id", "agent_id", "status", "assigned_at", "pickup_time", "expected_drop_time", "drop_time", "created_at", "updated_at"
) VALUES
    (1, 7, 'delivered', NOW() - INTERVAL '1 day 1 hour 54 minutes', NOW() - INTERVAL '1 day 1 hour 40 minutes', NOW() - INTERVAL '1 day 1 hour 15 minutes', NOW() - INTERVAL '1 day 1 hour 20 minutes', NOW() - INTERVAL '1 day 1 hour 54 minutes', NOW() - INTERVAL '1 day 1 hour 20 minutes'),
    (2, 7, 'delivered', NOW() - INTERVAL '2 days 3 hours 54 minutes', NOW() - INTERVAL '2 days 3 hours 35 minutes', NOW() - INTERVAL '2 days 3 hours 5 minutes', NOW() - INTERVAL '2 days 3 hours 0 minutes', NOW() - INTERVAL '2 days 3 hours 54 minutes', NOW() - INTERVAL '2 days 3 hours 0 minutes'),
    (3, 7, 'delivered', NOW() - INTERVAL '4 days 2 hours 54 minutes', NOW() - INTERVAL '4 days 2 hours 40 minutes', NOW() - INTERVAL '4 days 2 hours 30 minutes', NOW() - INTERVAL '4 days 2 hours 25 minutes', NOW() - INTERVAL '4 days 2 hours 54 minutes', NOW() - INTERVAL '4 days 2 hours 25 minutes'),
    (4, 7, 'delivered', NOW() - INTERVAL '10 days 1 hour 54 minutes', NOW() - INTERVAL '10 days 1 hour 40 minutes', NOW() - INTERVAL '10 days 1 hour 15 minutes', NOW() - INTERVAL '10 days 1 hour 22 minutes', NOW() - INTERVAL '10 days 1 hour 54 minutes', NOW() - INTERVAL '10 days 1 hour 22 minutes'),
    (9, 7, 'delivered', NOW() - INTERVAL '1 day 4 hours 53 minutes', NOW() - INTERVAL '1 day 4 hours 38 minutes', NOW() - INTERVAL '1 day 4 hours 15 minutes', NOW() - INTERVAL '1 day 4 hours 18 minutes', NOW() - INTERVAL '1 day 4 hours 53 minutes', NOW() - INTERVAL '1 day 4 hours 18 minutes'),
    (10, 8, 'delivered', NOW() - INTERVAL '6 days 2 hours 51 minutes', NOW() - INTERVAL '6 days 2 hours 35 minutes', NOW() - INTERVAL '6 days 2 hours 20 minutes', NOW() - INTERVAL '6 days 2 hours 15 minutes', NOW() - INTERVAL '6 days 2 hours 51 minutes', NOW() - INTERVAL '6 days 2 hours 15 minutes'),
    (11, 8, 'delivered', NOW() - INTERVAL '11 hours 54 minutes', NOW() - INTERVAL '11 hours 38 minutes', NOW() - INTERVAL '11 hours 15 minutes', NOW() - INTERVAL '11 hours 20 minutes', NOW() - INTERVAL '11 hours 54 minutes', NOW() - INTERVAL '11 hours 20 minutes'),
    (12, 8, 'delivered', NOW() - INTERVAL '2 days 54 minutes', NOW() - INTERVAL '2 days 38 minutes', NOW() - INTERVAL '2 days 25 minutes', NOW() - INTERVAL '2 days 20 minutes', NOW() - INTERVAL '2 days 54 minutes', NOW() - INTERVAL '2 days 20 minutes'),
    (13, 9, 'delivered', NOW() - INTERVAL '3 days 3 hours 49 minutes', NOW() - INTERVAL '3 days 3 hours 25 minutes', NOW() - INTERVAL '3 days 3 hours 0 minutes', NOW() - INTERVAL '3 days 2 hours 50 minutes', NOW() - INTERVAL '3 days 3 hours 49 minutes', NOW() - INTERVAL '3 days 2 hours 50 minutes'),
    (14, 9, 'delivered', NOW() - INTERVAL '8 days 1 hour 53 minutes', NOW() - INTERVAL '8 days 1 hour 38 minutes', NOW() - INTERVAL '8 days 1 hour 15 minutes', NOW() - INTERVAL '8 days 1 hour 19 minutes', NOW() - INTERVAL '8 days 1 hour 53 minutes', NOW() - INTERVAL '8 days 1 hour 19 minutes'),
    (15, 9, 'delivered', NOW() - INTERVAL '14 days 2 hours 54 minutes', NOW() - INTERVAL '14 days 2 hours 38 minutes', NOW() - INTERVAL '14 days 2 hours 15 minutes', NOW() - INTERVAL '14 days 2 hours 18 minutes', NOW() - INTERVAL '14 days 2 hours 54 minutes', NOW() - INTERVAL '14 days 2 hours 18 minutes'),
    (16, 10, 'delivered', NOW() - INTERVAL '17 hours 52 minutes', NOW() - INTERVAL '17 hours 35 minutes', NOW() - INTERVAL '17 hours 10 minutes', NOW() - INTERVAL '17 hours 15 minutes', NOW() - INTERVAL '17 hours 52 minutes', NOW() - INTERVAL '17 hours 15 minutes'),
    (17, 10, 'delivered', NOW() - INTERVAL '3 days 1 hour 54 minutes', NOW() - INTERVAL '3 days 1 hour 40 minutes', NOW() - INTERVAL '3 days 1 hour 25 minutes', NOW() - INTERVAL '3 days 1 hour 22 minutes', NOW() - INTERVAL '3 days 1 hour 54 minutes', NOW() - INTERVAL '3 days 1 hour 22 minutes'),
    (18, 10, 'delivered', NOW() - INTERVAL '5 days 2 hours 54 minutes', NOW() - INTERVAL '5 days 2 hours 38 minutes', NOW() - INTERVAL '5 days 2 hours 15 minutes', NOW() - INTERVAL '5 days 2 hours 20 minutes', NOW() - INTERVAL '5 days 2 hours 54 minutes', NOW() - INTERVAL '5 days 2 hours 20 minutes'),
    (24, 7, 'picked_up', NOW() - INTERVAL '34 minutes', NOW() - INTERVAL '8 minutes', NOW() + INTERVAL '15 minutes', NULL, NOW() - INTERVAL '34 minutes', NOW() - INTERVAL '8 minutes');

-- 7. REVIEWS (20 rows: mix of restaurant and delivery_agent reviews)
INSERT INTO "public"."reviews" (
    "order_id", "reviewer_id", "restaurant_id", "delivery_agent_id", "rating", "comment", "created_at", "updated_at"
) VALUES
    (1, 1, 1, NULL, 5, 'Juicy burgers and hot fries.', NOW() - INTERVAL '1 day 1 hour', NOW() - INTERVAL '1 day 1 hour'),
    (1, 1, NULL, 7, 5, 'Polite and fast rider.', NOW() - INTERVAL '1 day 55 minutes', NOW() - INTERVAL '1 day 55 minutes'),
    (2, 1, 1, NULL, 4, 'Good burger, took a bit long.', NOW() - INTERVAL '2 days 2 hours 50 minutes', NOW() - INTERVAL '2 days 2 hours 50 minutes'),
    (3, 1, 1, NULL, 5, 'Consistent quality every time.', NOW() - INTERVAL '4 days 2 hours 10 minutes', NOW() - INTERVAL '4 days 2 hours 10 minutes'),
    (9, 2, 2, NULL, 5, 'Authentic kacchi and great borhani.', NOW() - INTERVAL '1 day 4 hours', NOW() - INTERVAL '1 day 4 hours'),
    (9, 2, NULL, 7, 4, 'Delivered safely.', NOW() - INTERVAL '1 day 3 hours 50 minutes', NOW() - INTERVAL '1 day 3 hours 50 minutes'),
    (10, 2, 2, NULL, 5, 'Tender mutton and fragrant rice.', NOW() - INTERVAL '6 days 2 hours', NOW() - INTERVAL '6 days 2 hours'),
    (11, 3, 2, NULL, 4, 'Generous portion size.', NOW() - INTERVAL '11 hours 10 minutes', NOW() - INTERVAL '11 hours 10 minutes'),
    (11, 3, NULL, 8, 5, 'Right on time.', NOW() - INTERVAL '11 hours 5 minutes', NOW() - INTERVAL '11 hours 5 minutes'),
    (12, 3, 3, NULL, 4, 'Tasty Pad Thai noodles.', NOW() - INTERVAL '2 days 2 hours 10 minutes', NOW() - INTERVAL '2 days 2 hours 10 minutes'),
    (13, 3, 4, NULL, 2, 'Curry was too salty and late.', NOW() - INTERVAL '3 days 2 hours 40 minutes', NOW() - INTERVAL '3 days 2 hours 40 minutes'),
    (13, 3, NULL, 9, 3, 'Traffic delayed the drop-off.', NOW() - INTERVAL '3 days 2 hours 35 minutes', NOW() - INTERVAL '3 days 2 hours 35 minutes'),
    (14, 3, 3, NULL, 5, 'Fresh spring rolls and iced tea.', NOW() - INTERVAL '8 days 1 hour 10 minutes', NOW() - INTERVAL '8 days 1 hour 10 minutes'),
    (16, 4, 4, NULL, 2, 'Item was missing naan flavor.', NOW() - INTERVAL '17 hours', NOW() - INTERVAL '17 hours'),
    (16, 4, NULL, 10, 4, 'Helpful delivery agent.', NOW() - INTERVAL '16 hours 55 minutes', NOW() - INTERVAL '16 hours 55 minutes'),
    (17, 4, 1, NULL, 4, 'Solid burger deal.', NOW() - INTERVAL '3 days 1 hour 10 minutes', NOW() - INTERVAL '3 days 1 hour 10 minutes'),
    (18, 4, 2, NULL, 5, 'Loved the roast and kebab.', NOW() - INTERVAL '5 days 2 hours', NOW() - INTERVAL '5 days 2 hours'),
    (21, 5, 2, NULL, 5, 'Hot and fresh platter.', NOW() - INTERVAL '5 hours', NOW() - INTERVAL '5 hours'),
    (28, 6, 5, NULL, 5, 'Fresh healthy bowl.', NOW() - INTERVAL '12 days 2 hours', NOW() - INTERVAL '12 days 2 hours'),
    (29, 6, 5, NULL, 4, 'Nice salad dressing.', NOW() - INTERVAL '19 days 1 hour', NOW() - INTERVAL '19 days 1 hour');

-- 8. ORDER STATUS LOGS (Audit trail across key orders)
INSERT INTO "public"."order_status_logs" (
    "order_id", "status", "changed_at", "created_at"
) VALUES
    -- Full lifecycle for order 1 (Challenge #5)
    (1, 'placed', NOW() - INTERVAL '1 day 2 hours', NOW() - INTERVAL '1 day 2 hours'),
    (1, 'accepted', NOW() - INTERVAL '1 day 1 hour 55 minutes', NOW() - INTERVAL '1 day 1 hour 55 minutes'),
    (1, 'preparing', NOW() - INTERVAL '1 day 1 hour 48 minutes', NOW() - INTERVAL '1 day 1 hour 48 minutes'),
    (1, 'picked_up', NOW() - INTERVAL '1 day 1 hour 40 minutes', NOW() - INTERVAL '1 day 1 hour 40 minutes'),
    (1, 'delivered', NOW() - INTERVAL '1 day 1 hour 20 minutes', NOW() - INTERVAL '1 day 1 hour 20 minutes'),
    -- Cancelled order 5
    (5, 'placed', NOW() - INTERVAL '3 days 1 hour', NOW() - INTERVAL '3 days 1 hour'),
    (5, 'cancelled', NOW() - INTERVAL '3 days 45 minutes', NOW() - INTERVAL '3 days 45 minutes'),
    -- In-progress orders 23, 24, 27
    (23, 'placed', NOW() - INTERVAL '25 minutes', NOW() - INTERVAL '25 minutes'),
    (23, 'accepted', NOW() - INTERVAL '20 minutes', NOW() - INTERVAL '20 minutes'),
    (23, 'preparing', NOW() - INTERVAL '10 minutes', NOW() - INTERVAL '10 minutes'),
    (24, 'placed', NOW() - INTERVAL '40 minutes', NOW() - INTERVAL '40 minutes'),
    (24, 'accepted', NOW() - INTERVAL '35 minutes', NOW() - INTERVAL '35 minutes'),
    (24, 'preparing', NOW() - INTERVAL '22 minutes', NOW() - INTERVAL '22 minutes'),
    (24, 'picked_up', NOW() - INTERVAL '8 minutes', NOW() - INTERVAL '8 minutes'),
    (27, 'placed', NOW() - INTERVAL '5 minutes', NOW() - INTERVAL '5 minutes');

COMMIT;

SELECT 'users' AS table_name, COUNT(*) AS row_count FROM "public"."users"
UNION ALL SELECT 'restaurants', COUNT(*) FROM "public"."restaurants"
UNION ALL SELECT 'menu_items', COUNT(*) FROM "public"."menu_items"
UNION ALL SELECT 'orders', COUNT(*) FROM "public"."orders"
UNION ALL SELECT 'order_items', COUNT(*) FROM "public"."order_items"
UNION ALL SELECT 'delivery_assignments', COUNT(*) FROM "public"."delivery_assignments"
UNION ALL SELECT 'reviews', COUNT(*) FROM "public"."reviews"
UNION ALL SELECT 'order_status_logs', COUNT(*) FROM "public"."order_status_logs";