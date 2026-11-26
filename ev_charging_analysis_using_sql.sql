create database ev_charging_analytics;
use ev_charging_analytics;

create table stations(
station_id int primary key,
station_name varchar(100) not null,
location_type varchar(20) not null,
charger_type varchar(20) not null,
hourly_rate decimal(8,2) not null
);

CREATE TABLE charging_sessions (
    session_id INT PRIMARY KEY,
    station_id INT NOT NULL,
    user_id INT NOT NULL,
    plug_in_at DATETIME NOT NULL,
    charging_completed_at DATETIME NOT NULL,
    plug_out_at DATETIME NOT NULL,
    kwh_delivered DECIMAL(6, 2) NOT NULL,
    amount_billed DECIMAL(8, 2) NOT NULL,
    FOREIGN KEY (station_id) REFERENCES stations(station_id)
);



create table station_downtime(
downtime_id int primary key,
station_id int not null,
down_start_at datetime not null,
down_end_at datetime not null,
fault_reason varchar(100) not null,
foreign key (station_id) references stations(station_id)
);

INSERT INTO stations VALUES
(1, 'Phoenix Mall Bay 1', 'Mall', 'Fast_DC', 180.00),
(2, 'Phoenix Mall Bay 2', 'Mall', 'Standard_AC', 100.00),
(3, 'TechPark Tower A', 'Office', 'Standard_AC', 90.00),
(4, 'TechPark Tower B', 'Office', 'Fast_DC', 175.00),
(5, 'Expressway Plaza East', 'Highway', 'Fast_DC', 200.00),
(6, 'Expressway Plaza West', 'Highway', 'Standard_AC', 110.00);

INSERT INTO station_downtime VALUES
(101, 1, '2026-10-04 18:30:00', '2026-10-04 20:15:00', 'Connector Overheat'),
(102, 5, '2026-10-10 09:00:00', '2026-10-10 11:30:00', 'Grid Voltage Fluctuation'),
(103, 3, '2026-10-15 14:00:00', '2026-10-15 15:00:00', 'Firmware Reboot');


INSERT INTO charging_sessions VALUES
(1001, 1, 501, '2026-10-03 19:00:00', '2026-10-03 19:45:00', '2026-10-03 21:30:00', 32.50, 135.00),
(1002, 3, 502, '2026-10-05 09:15:00', '2026-10-05 12:15:00', '2026-10-05 17:30:00', 24.00, 270.00),
(1003, 5, 503, '2026-10-06 08:00:00', '2026-10-06 08:40:00', '2026-10-06 08:50:00', 36.00, 133.33),
(1004, 1, 501, '2026-10-07 19:30:00', '2026-10-07 20:15:00', '2026-10-07 22:00:00', 30.00, 135.00),
(1005, 4, 504, '2026-10-08 10:00:00', '2026-10-08 10:50:00', '2026-10-08 11:05:00', 38.20, 145.83);

-- 1. Active Charging vs. Idle Blocking by Location Type

SELECT
    st.location_type,
    COUNT(cs.session_id) AS total_sessions,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, cs.plug_in_at, cs.charging_completed_at)), 1) AS avg_active_mins,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, cs.charging_completed_at, cs.plug_out_at)), 1) AS avg_idle_mins
FROM charging_sessions cs
JOIN stations st ON cs.station_id = st.station_id
GROUP BY st.location_type
ORDER BY avg_idle_mins DESC;

-- 2. Station Revenue & Energy Ranking
SELECT
    st.station_name,
    st.location_type,
    st.charger_type,
    COUNT(cs.session_id) AS sessions_count,
    ROUND(SUM(cs.kwh_delivered), 2) AS total_kwh,
    ROUND(SUM(cs.amount_billed), 2) AS total_revenue,
    RANK() OVER (ORDER BY SUM(cs.amount_billed) DESC) AS revenue_rank
FROM stations st
LEFT JOIN charging_sessions cs ON st.station_id = cs.station_id
GROUP BY st.station_id, st.station_name, st.location_type, st.charger_type;

-- 4. Downtime Hours & Fault Frequency
SELECT
    st.station_name,
    sd.fault_reason,
    COUNT(sd.downtime_id) AS outage_count,
    ROUND(SUM(TIMESTAMPDIFF(MINUTE, sd.down_start_at, sd.down_end_at)) / 60.0, 2) AS total_downtime_hours
FROM station_downtime sd
JOIN stations st ON sd.station_id = st.station_id
GROUP BY st.station_name, sd.fault_reason
ORDER BY total_downtime_hours DESC;

--  6. Weekday vs. Weekend Usage Shift
SELECT
    CASE
        WHEN DAYOFWEEK(plug_in_at) IN (1, 7) THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    COUNT(*) AS total_sessions,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, charging_completed_at, plug_out_at)), 1) AS avg_idle_mins
FROM charging_sessions
GROUP BY day_type;


