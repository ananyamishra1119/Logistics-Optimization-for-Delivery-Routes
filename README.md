# Logistics Optimization for Delivery Routes – FedEx

SQL-driven analysis of FedEx shipment data to identify delay drivers and improve route, warehouse and delivery efficiency.

## Problem Statement

FedEx faces delivery delays due to route congestion, weather disruptions, customs clearance, and operational inefficiencies, impacting on-time delivery and customer satisfaction. This project uses data analytics to identify delay drivers and improve route, warehouse, and shipment efficiency.

## Objective

- Analyze shipment performance, optimize routes, and enhance delivery efficiency across FedEx's global network.
- Identify delay patterns and operational inefficiencies.
- Optimize hub and route combinations for improved transit times.
- Analyze agent and warehouse level performance.

## Dataset

- **Orders** — Order ID, Customer ID, Order Date, Route ID, Warehouse ID, Order Amount, Delivery Type, Payment Mode
- **Routes** — Route ID, Source/Destination City & Country, Distance KM, Avg Transit Time Hours
- **Warehouses** — Warehouse ID, City, Country, Capacity per day, Manager Name
- **Delivery Agents** — Agent ID, Agent Name, Zone, Zone Country, Experience Years, Avg Rating
- **Shipment Tracking** — Shipment ID, Order ID, Agent ID, Route ID, Warehouse ID, Pickup/Delivery Date, Delivery Status, Delay Hours, Delivery Feedback

## Tools Used

- MySQL Workbench
- SQL (CTEs, window functions, joins, aggregations, subqueries)
- Power BI (dashboarding)

## Analysis Performed

**On-Time Delivery Performance** — Overall on-time % using conditional aggregation; warehouse-wise ranking using window functions (RANK() OVER).

**Route Delay Analysis** — Average delay hours by route; routes with >10% shipments in transit/returned using CTEs; route efficiency ratio (distance/transit time); average transit time via route-shipment joins.

**Warehouse Analysis** — Top warehouses by average delay using JOINs; warehouses exceeding global average delay using CTEs and CROSS JOIN; on-time ranking; warehouse utilization % (shipment count vs capacity).

**Delivery Analysis** — Delay comparison across delivery types (Express vs Standard); top 5 vs bottom 5 performing agents compared on rating and experience using nested subqueries and UNION ALL.

**Delay, Source Country & Shipment Analysis** — Delay reason frequency; average delay by source country; most delayed shipments using TIMESTAMPDIFF.

## Key Insights

- Overall on-time delivery rate is just 6.80%. Warehouse W008 performs best at 10.71%, W007 worst at 2.08%.
- Route R002 has the highest average delay at 41.04 hours; R020 and R018 also show high delay with elevated in-transit/returned rates.
- Route R003 has the lowest efficiency ratio (38); R019 the highest (545). R004 has the longest average transit time (49.1 hrs).
- Warehouses W004, W003, and W008 have the highest average delay hours; many warehouses exceed the global average delay.
- Warehouse W010 has the highest utilization (10.3%); W009 the lowest (3.0%).
- Express and Standard delivery show minimal delay difference (22.5 vs 20.85 hours) — express delivery has room for improvement.
- Top-performing agents (by on-time rate) surprisingly have lower average ratings and experience than bottom-performing agents — delays aren't explained by agent skill.
- Traffic (48.6%) and weather (29.3%) are the leading delay reasons.
- UAE (41.04 hrs) and Turkey (32.80 hrs) have the highest average delays; Canada (9.72 hrs) and Japan (11.95 hrs) the lowest.
- The most delayed shipment (S00490) recorded 279 hours of delay; several shipments exceeded 250 hours.

## Recommendations

- Optimize high-delay routes like R002 and low-efficiency, high-transit-time routes.
- Improve operational efficiency at underperforming warehouses (W003, W004, W006, W007) — low on-time %, high delay, low utilization.
- Reduce express delivery delays through targeted route optimization.
- Address country-specific delay drivers in UAE, Turkey, China, Singapore, and UK.
