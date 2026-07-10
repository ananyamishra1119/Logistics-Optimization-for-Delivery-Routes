create database Fedex;
use fedex;
select * from delivery;
select * from warehouses;
select * from routes;
select * from shipments;
select * from orders;

-- TASK 1 : DATA CLEANING AND PREPARATION
-- a) IDENTIFYING DUPLICATES
SELECT order_id, COUNT(*) FROM orders GROUP BY order_id HAVING COUNT(*) > 1;
SELECT shipment_id, COUNT(*) FROM shipments GROUP BY shipment_id HAVING COUNT(*) > 1;
SELECT agent_id, COUNT(*) FROM delivery GROUP BY agent_id HAVING COUNT(*) > 1;
SELECT route_id, COUNT(*) FROM routes GROUP BY route_id HAVING COUNT(*) > 1;
SELECT warehouse_id, COUNT(*) FROM warehouses GROUP BY warehouse_id HAVING COUNT(*) > 1;

-- b) IDENTIFYING NULL
SELECT * FROM orders WHERE order_id IS NULL OR customer_id IS NULL OR order_date IS NULL;
SELECT * FROM delivery WHERE agent_id IS NULL;
SELECT * FROM warehouses WHERE warehouse_id IS NULL;
SELECT * FROM routes WHERE route_id IS NULL;
SELECT * FROM shipments WHERE delay_hours IS NULL OR shipment_id IS NULL;

-- c) CHANGING DATE DATA TYPE
UPDATE orders SET order_date = STR_TO_DATE(order_date, '%Y-%m-%d %H:%i:%s');
ALTER TABLE orders MODIFY COLUMN order_date DATETIME;
ALTER TABLE shipments MODIFY COLUMN pickup_date DATETIME;
ALTER TABLE shipments MODIFY COLUMN delivery_date DATETIME;

-- d) ENSURING NO DELIVERY DATE BEFORE PICKUP DATE
SELECT * FROM shipments WHERE delivery_date < pickup_date;
-- SELECT *, CASE WHEN delivery_date < pickup_date THEN 'Invalid Record' ELSE 'Valid Record' END as Date_Status FROM shipments;

-- e) REFERENTIAL INTEGRITY
SELECT o.* FROM orders o LEFT JOIN routes r ON o.route_id = r.route_id WHERE r.route_id IS NULL;
SELECT o.* FROM orders o LEFT JOIN warehouses w ON o.warehouse_id = w.warehouse_id where w.warehouse_id IS NULL;
SELECT s.* FROM shipments s LEFT JOIN orders o ON s.order_id = o.order_id WHERE o.order_id IS NULL;
SELECT s.* FROM shipments s LEFT JOIN routes r ON s.route_id = r.route_id WHERE r.route_id IS NULL;
SELECT s.* FROM shipments s LEFT JOIN warehouses w ON s.warehouse_id = w.warehouse_id WHERE w.warehouse_id IS NULL;
SELECT s.* FROM shipments s LEFT JOIN delivery d ON s.agent_id = d.agent_id WHERE d.agent_id IS NULL;

-- TASK 2 : DELIVERY DELAY ANALYSIS
-- a) CALCULATE DELIVERY DELAY (IN HOURS) FOR EACH SHIPMENT (Delivery_Date – Pickup_Date)
SELECT shipment_id, delivery_date, pickup_date,
TIMESTAMPDIFF(HOUR, pickup_date, delivery_date) AS delivery_delay_hours
FROM shipments ORDER BY delivery_delay_hours DESC LIMIT 10;

-- b) FIND THE TOP 10 DELAYED ROUTES BASED ON AVERAGE DELAY HOURS
SELECT r.route_id, r.source_city, r.destination_city, ROUND(AVG(s.delay_hours),2) AS delay
FROM routes r JOIN shipments s on r.route_id = s.route_id
GROUP BY r.route_id, r.source_city, r.destination_city ORDER BY delay DESC LIMIT 10;

-- c) RANKING SHIPMENTS BY DELAY WITHIN WAREHOUSE_ID USING WINDOW FUNCTIONS
SELECT shipment_id, warehouse_id, delay_hours, RANK() OVER
(PARTITION BY warehouse_id ORDER BY delay_hours DESC) AS delay_rank FROM shipments;

-- d) AVERAGE DELAY PER DELIVERY TYPE
SELECT o.delivery_type, ROUND(AVG(s.delay_hours),2) as avg_delay_hours 
FROM orders o JOIN shipments s on o.order_id = s.order_id
GROUP BY o.delivery_type ORDER BY avg_delay_hours DESC;

-- TASK 3 : ROUTE OPTIMIZATION INSIGHTS
-- CALCULATING FOR EACH ROUTE
-- a) AVERAGE TRANSIT TIME (IN HOURS) ACROSS ALL SHIPMENTS
SELECT r.route_id, ROUND(AVG(r.avg_transit_time_hours),2) AS avg_transit_time_hours
FROM routes r JOIN shipments s ON r.route_id = s.route_id GROUP BY r.route_id ORDER BY avg_transit_time_hours DESC;

-- b) CALCULATING AVERAGE DELAY IN HOURS PER ROUTE
SELECT route_id, ROUND(AVG(delay_hours),2) as avg_delay_hours from shipments
GROUP BY route_id ORDER BY avg_delay_hours DESC;

-- c) CALCULATING DISTANCE TO TIME EFFICIENCY RATIO (DISTANCE/AVG_TRANSIT_TIME)
SELECT route_id, ROUND(distance_km/avg_transit_time_hours,2) as efficiency_ratio FROM routes ORDER BY efficiency_ratio DESC;

-- d) FINDING ROUTES WITH >20% SHIPMENTS DELAYED BEYOND THE EXPECTED TRANSIT TIME
SELECT r.route_id, count(s.shipment_id) AS shipment_count, r.avg_transit_time_hours,
round(AVG(TIMESTAMPDIFF(HOUR, s.pickup_date, s.delivery_date)),2) AS actual
FROM routes r JOIN shipments s ON r.route_id = s.route_id
GROUP BY s.route_id, r.Avg_Transit_Time_Hours
order by r.route_id;

WITH route_delay AS (SELECT r.route_id,
ROUND(100 * AVG(CASE WHEN TIMESTAMPDIFF(HOUR, s.pickup_date, s.delivery_date) > r.avg_transit_time_hours
THEN 1 ELSE 0 END),2) AS percent
FROM routes r JOIN shipments s ON r.route_id=s.route_id GROUP BY r.route_id)
SELECT route_id, percent FROM route_delay
WHERE percent > 20 ORDER BY percent DESC;

-- TASK 4 : WAREHOUSE PERFORMANCE
-- a) TOP 3 WAREHOUSE WITH HIGHEST AVERAGE DELAY IN SHIPMENTS DISPATCHED
SELECT w.warehouse_id, w.city, w.country, ROUND(AVG(s.delay_hours),2) AS avg_delay_hours
FROM warehouses w JOIN shipments s ON w.warehouse_id = s.warehouse_id
GROUP BY w.warehouse_id, w.city, w.country ORDER BY avg_delay_hours DESC LIMIT 3;

-- b) TOTAL SHIPMENTS VS DELAYED SHIPMENTS FOR EACH WAREHOUSE
SELECT warehouse_id, COUNT(*) AS total_shipments,
SUM(CASE WHEN delay_hours > 0 THEN 1 ELSE 0 END) AS delayed_shipments,
ROUND(100*SUM(CASE WHEN delay_hours > 0 THEN 1 ELSE 0 END) / COUNT(*),2) AS percent FROM shipments
GROUP BY warehouse_id;

-- c) IDENTIFYING WAREHOUSES WITH AVERAGE DELAY > GLOBAL AVERAGE DELAY USING CTE
WITH warehouseavg AS (
SELECT warehouse_id, ROUND(AVG(delay_hours),2) AS wh_avg FROM shipments GROUP BY warehouse_id),
globalavg AS (
SELECT ROUND(AVG(delay_hours),2) AS global_avg FROM shipments)
SELECT w.warehouse_id, w.wh_avg, g.global_avg
FROM warehouseavg w CROSS JOIN globalavg g
WHERE w.wh_avg > g.global_avg;

-- d) RANKING WAREHOUSES BY ON-TIME DELIVERY PERCENTAGE
WITH percent AS (
SELECT warehouse_id, AVG(CASE WHEN delay_hours <= 0 THEN 1 ELSE 0 END) AS notdelay FROM shipments GROUP BY warehouse_id)
SELECT warehouse_id, ROUND(100*notdelay,2) AS ontime_percent, RANK() OVER (ORDER BY notdelay DESC) as ranking FROM percent;

-- TASK 5 : DELIVERY AGENT PERFORMANCE
-- a) RANKING DELIVERY AGENTS PER ROUTE BY ON TIME DELIVERY PERCENTAGE
WITH percent AS (
SELECT d.agent_id, s.route_id, AVG(CASE WHEN delay_hours <= 0 THEN 1 ELSE 0 END) AS nodelay
FROM delivery d JOIN shipments s ON d.agent_id = s.agent_id GROUP BY s.route_id, d.agent_id)
SELECT route_id, agent_id, ROUND(100*nodelay,2) AS on_time_percent,
RANK() OVER (PARTITION BY route_id ORDER BY nodelay DESC) as ranking FROM percent;

-- b) DELIVERY AGENTS WITH ON TIME PERCENTAGE LESS THAN 85%
WITH percent AS (
SELECT agent_id, 100*ROUND(AVG(CASE WHEN delay_hours <= 0 THEN 1 ELSE 0 END),2) AS ontime_percent
FROM shipments GROUP BY agent_id)
SELECT agent_id, ontime_percent FROM percent WHERE ontime_percent < 85 ORDER BY ontime_percent DESC;

-- c) AVG RATING AND EXPERIENCE OF TOP 5 AND BOTTOM 5 AGENTS
SELECT 'Top 5' AS category, AVG(avg_rating) AS avg_rating, AVG(experience_years) AS avg_exp_years FROM delivery WHERE agent_id IN
(SELECT * FROM (SELECT agent_id FROM shipments GROUP BY agent_id ORDER BY AVG(CASE WHEN delay_hours <= 0 THEN 1 ELSE 0 END)
DESC LIMIT 5)t)
UNION ALL
SELECT 'Bottom 5' AS category, ROUND(AVG(avg_rating),2), ROUND(AVG(experience_years),4) FROM delivery WHERE agent_id IN
(SELECT * FROM (SELECT agent_id FROM shipments GROUP BY agent_id ORDER BY AVG(CASE WHEN delay_hours <= 0 THEN 1 ELSE 0 END)
ASC LIMIT 5)b);

-- TASK 6 : SHIPMENT TRACKING ANALYTICS
-- a) LATEST STATUS AND LATEST DELIVERY DATE FOR EACH SHIPMENT
SELECT shipment_id, delivery_date AS latest_date, delivery_status AS latest_status FROM shipments;

-- b) IDENTIFYING ROUTES WITH MAJORITY SHIPMENTS IN TRANSIT OR RETURNED
WITH ROUTE AS (
SELECT route_id, 100*AVG(CASE WHEN delivery_status IN ('In Transit', 'Returned') THEN 1 ELSE 0 END)
AS shipment_percent FROM shipments GROUP BY route_id ORDER BY route_id)
SELECT route_id, shipment_percent FROM Route where shipment_percent > 10;

-- c) MOST FREQUENT DELAY REASONS
SELECT delay_reason, COUNT(*) as frequency FROM shipments GROUP BY delay_reason ORDER BY frequency DESC;

-- d) ORDERS WITH EXCEPTIONALLY HIGH DELAY (>120 HOURS)
SELECT order_id, ROUND(SUM(delay_hours),2) AS delay_hour
FROM shipments GROUP BY order_id HAVING delay_hour>120 ORDER BY delay_hour DESC;

-- TASK 7 : ADVANCED KPI TRACKING
-- a) AVERAGE DELIVERY DELAY PER SOURCE COUNTRY
SELECT r.source_country, ROUND(AVG(s.delay_hours),2) AS avg_delay
FROM routes r JOIN shipments s ON r.route_id = s.route_id
GROUP BY r.source_country ORDER BY avg_delay DESC; 

-- b) ON TIME DELIVERY PERCENTAGE (TOTAL ON_TIME DELIVERIES / TOTAL DELIVERIES * 100)
SELECT ROUND(100*AVG(CASE WHEN delay_hours <= 0 THEN 1 ELSE 0 END),2) AS ontime_percent FROM shipments;

-- c) AVERAGE DELAY IN HOURS PER ROUTE_ID
SELECT route_id, ROUND(AVG(delay_hours),2) AS avg_delay FROM shipments GROUP BY route_id ORDER BY avg_delay DESC;

-- d) WAREHOUSE UTILIZATION % = SHIPMENTS_HANDLED / CAPACITY_PER_DAY * 100
SELECT w.warehouse_id, w.capacity_per_day, COUNT(s.shipment_id) AS total_shipment,
ROUND(100.0*(COUNT(s.shipment_id)/w.capacity_per_day),2) AS warehouse_utilization_percent
FROM warehouses w JOIN shipments s ON w.warehouse_id = s.warehouse_id
GROUP BY w.warehouse_id, capacity_per_day ORDER BY warehouse_utilization_percent DESC;