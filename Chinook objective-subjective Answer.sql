-- Check for missing values in all columns of each table
SELECT 'album' AS table_name, COUNT(*) AS missing_values FROM album WHERE album_id IS NULL OR title IS NULL OR artist_id IS NULL
UNION ALL
SELECT 'artist', COUNT(*) FROM artist WHERE artist_id IS NULL OR name IS NULL
UNION ALL
SELECT 'customer', COUNT(*) FROM customer WHERE customer_id IS NULL OR first_name IS NULL OR last_name IS NULL OR email IS NULL
UNION ALL
SELECT 'employee', COUNT(*) FROM employee WHERE employee_id IS NULL OR last_name IS NULL OR first_name IS NULL
UNION ALL
SELECT 'genre', COUNT(*) FROM genre WHERE genre_id IS NULL OR name IS NULL
UNION ALL
SELECT 'invoice', COUNT(*) FROM invoice WHERE invoice_id IS NULL OR customer_id IS NULL OR total IS NULL
UNION ALL
SELECT 'invoice_line', COUNT(*) FROM invoice_line WHERE invoice_line_id IS NULL OR invoice_id IS NULL OR track_id IS NULL OR unit_price IS NULL OR quantity IS NULL
UNION ALL
SELECT 'media_type', COUNT(*) FROM media_type WHERE media_type_id IS NULL OR name IS NULL
UNION ALL
SELECT 'playlist', COUNT(*) FROM playlist WHERE playlist_id IS NULL OR name IS NULL
UNION ALL
SELECT 'track', COUNT(*) FROM track WHERE track_id IS NULL OR name IS NULL OR media_type_id IS NULL OR unit_price IS NULL;

-- Check for duplicate values in each table
SELECT 'album' AS table_name, COUNT(*) - COUNT(DISTINCT album_id) AS duplicates FROM album
UNION ALL
SELECT 'artist', COUNT(*) - COUNT(DISTINCT artist_id) FROM artist
UNION ALL
SELECT 'customer', COUNT(*) - COUNT(DISTINCT customer_id) FROM customer
UNION ALL
SELECT 'employee', COUNT(*) - COUNT(DISTINCT employee_id) FROM employee
UNION ALL
SELECT 'genre', COUNT(*) - COUNT(DISTINCT genre_id) FROM genre
UNION ALL
SELECT 'invoice', COUNT(*) - COUNT(DISTINCT invoice_id) FROM invoice
UNION ALL
SELECT 'invoice_line', COUNT(*) - COUNT(DISTINCT invoice_line_id) FROM invoice_line
UNION ALL
SELECT 'media_type', COUNT(*) - COUNT(DISTINCT media_type_id) FROM media_type
UNION ALL
SELECT 'playlist', COUNT(*) - COUNT(DISTINCT playlist_id) FROM playlist
UNION ALL
SELECT 'track', COUNT(*) - COUNT(DISTINCT track_id) FROM track;

-- Find top-selling tracks and top artist in the USA with their famous genres
SELECT track.name AS track_name, artist.name AS artist_name, genre.name AS genre_name, SUM(invoice_line.quantity) AS total_sales
FROM invoice_line
JOIN track ON invoice_line.track_id = track.track_id
JOIN album ON track.album_id = album.album_id
JOIN artist ON album.artist_id = artist.artist_id
JOIN genre ON track.genre_id = genre.genre_id
JOIN invoice ON invoice_line.invoice_id = invoice.invoice_id
WHERE invoice.billing_country = 'USA'
GROUP BY track.name, artist.name, genre.name
ORDER BY total_sales DESC
LIMIT 5;

-- Customer demographic breakdown
SELECT country, COUNT(*) AS customer_count FROM customer GROUP BY country ORDER BY customer_count DESC;

-- Total revenue and number of invoices for each country, state, and city
SELECT billing_country, billing_state, billing_city, COUNT(invoice_id) AS total_invoices, SUM(total) AS total_revenue
FROM invoice
GROUP BY billing_country, billing_state, billing_city
ORDER BY total_revenue DESC;

-- Top 5 customers by total revenue in each country
SELECT customer.customer_id, customer.first_name, customer.last_name, invoice.billing_country, SUM(invoice.total) AS total_spent
FROM customer
JOIN invoice ON customer.customer_id = invoice.customer_id
GROUP BY customer.customer_id, customer.first_name, customer.last_name, invoice.billing_country
ORDER BY invoice.billing_country, total_spent DESC
LIMIT 5;

-- Identify the top-selling track for each customer
SELECT customer.customer_id, customer.first_name, customer.last_name, track.name AS top_track, SUM(invoice_line.quantity) AS track_sales
FROM customer
JOIN invoice ON customer.customer_id = invoice.customer_id
JOIN invoice_line ON invoice.invoice_id = invoice_line.invoice_id
JOIN track ON invoice_line.track_id = track.track_id
GROUP BY customer.customer_id, customer.first_name, customer.last_name, track.name
ORDER BY customer.customer_id, track_sales DESC;

-- Identify patterns in customer purchasing behavior
SELECT customer.customer_id, COUNT(invoice.invoice_id) AS purchase_frequency, AVG(invoice.total) AS avg_order_value, invoice.payment_method
FROM customer
JOIN invoice ON customer.customer_id = invoice.customer_id
GROUP BY customer.customer_id, invoice.payment_method
ORDER BY purchase_frequency DESC;

-- Customer churn rate (customers with no purchase in last 3 months)
SELECT COUNT(*) AS churned_customers FROM customer
WHERE customer_id NOT IN (SELECT DISTINCT customer_id FROM invoice WHERE invoice_date >= DATE_SUB(NOW(), INTERVAL 3 MONTH));

-- Percentage of total sales contributed by each genre in the USA
SELECT genre.name AS genre, SUM(invoice_line.quantity) AS total_sales, (SUM(invoice_line.quantity) / (SELECT SUM(quantity) FROM invoice_line)) * 100 AS sales_percentage
FROM invoice_line
JOIN track ON invoice_line.track_id = track.track_id
JOIN genre ON track.genre_id = genre.genre_id
JOIN invoice ON invoice_line.invoice_id = invoice.invoice_id
WHERE invoice.billing_country = 'USA'
GROUP BY genre.name
ORDER BY total_sales DESC;

-- Find customers who have purchased tracks from at least 3 different genres
SELECT invoice.customer_id, customer.first_name, customer.last_name, COUNT(DISTINCT track.genre_id) AS genre_count
FROM invoice
JOIN invoice_line ON invoice.invoice_id = invoice_line.invoice_id
JOIN track ON invoice_line.track_id = track.track_id
JOIN customer ON invoice.customer_id = customer.customer_id
GROUP BY invoice.customer_id, customer.first_name, customer.last_name
HAVING genre_count >= 3
ORDER BY genre_count DESC;

-- Rank genres based on their sales performance in the USA
SELECT genre.name AS genre, SUM(invoice_line.quantity) AS total_sales, RANK() OVER (ORDER BY SUM(invoice_line.quantity) DESC) AS genre_rank
FROM invoice_line
JOIN track ON invoice_line.track_id = track.track_id
JOIN genre ON track.genre_id = genre.genre_id
JOIN invoice ON invoice_line.invoice_id = invoice.invoice_id
WHERE invoice.billing_country = 'USA'
GROUP BY genre.name
ORDER BY total_sales DESC;

-- Identify customers who have not made a purchase in the last 3 months
SELECT customer.customer_id, customer.first_name, customer.last_name
FROM customer
WHERE customer.customer_id NOT IN (
    SELECT DISTINCT customer_id FROM invoice WHERE invoice_date >= DATE_SUB(NOW(), INTERVAL 3 MONTH)
)
ORDER BY customer.customer_id;

-- Subjective Questions

-- To determine the top-selling genres in the USA:
SELECT g.name AS genre, SUM(il.unit_price * il.quantity) AS total_sales
FROM invoice i
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY g.name
ORDER BY total_sales DESC
LIMIT 3;

-- To determine the top-selling genres in countries other than the USA:
WITH GenreSales AS (
    SELECT 
        i.billing_country, 
        g.name AS genre, 
        SUM(il.unit_price * il.quantity) AS total_sales,
        RANK() OVER (PARTITION BY i.billing_country ORDER BY SUM(il.unit_price * il.quantity) DESC) AS genre_rank
    FROM invoice i
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    JOIN track t ON il.track_id = t.track_id
    JOIN genre g ON t.genre_id = g.genre_id
    WHERE i.billing_country <> 'USA'
    GROUP BY i.billing_country, g.name
)
SELECT billing_country, genre, total_sales
FROM GenreSales
WHERE genre_rank = 1
ORDER BY billing_country;

-- To compare purchasing behaviour between long-term and new customers:
WITH CustomerFirstPurchase AS (
    SELECT 
        customer_id, 
        MIN(invoice_date) AS first_purchase_date
    FROM invoice
    GROUP BY customer_id
),
CustomerPurchaseStats AS (
    SELECT 
        i.customer_id, 
        cfp.first_purchase_date,
        COUNT(i.invoice_id) AS total_purchases,
        SUM(i.total) AS total_spent,
        SUM(il.quantity) AS total_tracks
    FROM invoice i
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    JOIN CustomerFirstPurchase cfp ON i.customer_id = cfp.customer_id
    GROUP BY i.customer_id
)
SELECT 
    CASE 
        WHEN first_purchase_date < DATE('now', '-1 year') THEN 'Long-Term Customer'
        ELSE 'New Customer'
    END AS customer_type,
    AVG(total_purchases) AS avg_purchases,
    AVG(total_spent) AS avg_spent_per_customer,
    AVG(total_tracks) AS avg_tracks_purchased
FROM CustomerPurchaseStats
GROUP BY customer_type;

--  To find genres that are frequently purchased together:
SELECT g1.name AS genre1, g2.name AS genre2, COUNT(*) AS frequency
FROM invoice_line il1
JOIN track t1 ON il1.track_id = t1.track_id
JOIN genre g1 ON t1.genre_id = g1.genre_id
JOIN invoice_line il2 ON il1.invoice_id = il2.invoice_id AND il1.track_id <> il2.track_id
JOIN track t2 ON il2.track_id = t2.track_id
JOIN genre g2 ON t2.genre_id = g2.genre_id
GROUP BY genre1, genre2
ORDER BY frequency DESC
LIMIT 10;

--  To calculate total revenue, number of customers, and churn rate by country:
WITH CustomerActivity AS (
    SELECT 
        i.billing_country, 
        i.customer_id,
        MAX(i.invoice_date) AS last_purchase_date
    FROM invoice i
    GROUP BY i.billing_country, i.customer_id
),
ChurnedCustomers AS (
    SELECT 
        billing_country, 
        COUNT(customer_id) AS churned_customers
    FROM CustomerActivity
    WHERE last_purchase_date < DATE_SUB(NOW(), INTERVAL 3 MONTH)
    GROUP BY billing_country
)
SELECT 
    i.billing_country, 
    COUNT(DISTINCT i.customer_id) AS total_customers, 
    SUM(i.total) AS total_revenue,
    ROUND(AVG(i.total), 2) AS avg_spent_per_customer,
    COALESCE(cc.churned_customers, 0) AS churned_customers,
    ROUND((COALESCE(cc.churned_customers, 0) * 100.0 / COUNT(DISTINCT i.customer_id)), 2) AS churn_rate
FROM invoice i
LEFT JOIN ChurnedCustomers cc ON i.billing_country = cc.billing_country
GROUP BY i.billing_country, cc.churned_customers
ORDER BY total_revenue DESC;

--  SQL Query to Identify High-Risk Customers (No Purchases in Last 3 Months)
WITH LastPurchase AS (
    SELECT customer_id, MAX(invoice_date) AS last_purchase_date
    FROM invoice
    GROUP BY customer_id
)
SELECT c.customer_id, c.first_name, c.last_name, c.country, lp.last_purchase_date
FROM customer c
LEFT JOIN LastPurchase lp ON c.customer_id = lp.customer_id
WHERE lp.last_purchase_date < DATE('now', '-3 months')
ORDER BY lp.last_purchase_date ASC;

--  SQL Query to Calculate CLV for Each Customer
WITH CustomerSpending AS (
    SELECT 
        i.customer_id, 
        SUM(i.total) AS total_spent,
        COUNT(i.invoice_id) AS purchase_count,
        DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) / 365.0 AS customer_lifespan
    FROM invoice i
    GROUP BY i.customer_id
),
CustomerEngagement AS (
    SELECT 
        i.customer_id, 
        MAX(i.invoice_date) AS last_purchase_date,
        CASE 
            WHEN MAX(i.invoice_date) < DATE_SUB(NOW(), INTERVAL 6 MONTH) THEN 'Churned'
            WHEN MAX(i.invoice_date) BETWEEN DATE_SUB(NOW(), INTERVAL 6 MONTH) AND DATE_SUB(NOW(), INTERVAL 3 MONTH) THEN 'At Risk'
            ELSE 'Active'
        END AS engagement_status
    FROM invoice i
    GROUP BY i.customer_id
)
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    cs.total_spent / NULLIF(cs.purchase_count, 0) AS avg_purchase_value,
    cs.purchase_count / NULLIF(cs.customer_lifespan, 0) AS purchase_frequency,
    cs.customer_lifespan,
    (cs.total_spent / NULLIF(cs.purchase_count, 0)) 
        * (cs.purchase_count / NULLIF(cs.customer_lifespan, 0)) 
        * cs.customer_lifespan AS clv,
    ce.engagement_status
FROM CustomerSpending cs
JOIN customer c ON cs.customer_id = c.customer_id
JOIN CustomerEngagement ce ON cs.customer_id = ce.customer_id
ORDER BY clv DESC;

--  SQL Query to Analyze Promotion Impact on Sales
WITH PromoSales AS (
    SELECT 
        DATE(invoice_date) AS invoice_date,
        SUM(total) AS total_sales,
        COUNT(DISTINCT customer_id) AS unique_customers
    FROM invoice
    WHERE invoice_date BETWEEN '2023-06-01' AND '2023-06-30'  -- Promotion period
    GROUP BY DATE(invoice_date)
), 
PrePromoSales AS (
    SELECT 
        DATE(invoice_date) AS invoice_date,
        SUM(total) AS total_sales,
        COUNT(DISTINCT customer_id) AS unique_customers
    FROM invoice
    WHERE invoice_date BETWEEN '2023-05-01' AND '2023-05-31'  -- Month before promotion
    GROUP BY DATE(invoice_date)
)
SELECT 
    ps.invoice_date,
    COALESCE(ps.total_sales, 0) AS promo_sales,
    COALESCE(pps.total_sales, 0) AS pre_promo_sales,
    (COALESCE(ps.total_sales, 0) - COALESCE(pps.total_sales, 0)) AS sales_increase,
    ROUND(
        (COALESCE(ps.total_sales, 0) - COALESCE(pps.total_sales, 0)) / NULLIF(pps.total_sales, 0) * 100, 
        2
    ) AS sales_growth_percentage,
    (COALESCE(ps.unique_customers, 0) - COALESCE(pps.unique_customers, 0)) AS new_customers_gained,
    ROUND(
        (COALESCE(ps.unique_customers, 0) - COALESCE(pps.unique_customers, 0)) / NULLIF(pps.unique_customers, 0) * 100, 
        2
    ) AS customer_growth_percentage
FROM PromoSales ps
LEFT JOIN PrePromoSales pps 
    ON DAY(ps.invoice_date) = DAY(pps.invoice_date)  -- Compare the same day in different months
ORDER BY ps.invoice_date;

--  1. Identify High-Value Customers:
SELECT customer_id, SUM(total) AS total_spent
FROM invoice
GROUP BY customer_id
ORDER BY total_spent DESC
LIMIT 10;

--  2. Detect Churned Customers (No Purchases in Last 3 Months):
SELECT customer_id, MAX(invoice_date) AS last_purchase_date
FROM invoice
GROUP BY customer_id
HAVING last_purchase_date < DATE_SUB(CURDATE(), INTERVAL 3 MONTH);

--  3. Find Most Popular Genres:
SELECT g.name, COUNT(il.track_id) AS total_sales
FROM genre g
JOIN track t ON g.genre_id = t.genre_id
JOIN invoice_line il ON t.track_id = il.track_id
GROUP BY g.name
ORDER BY total_sales DESC;

--  4. Identify Countries with High Sales Potential:
SELECT billing_country, SUM(total) AS total_revenue
FROM invoice
GROUP BY billing_country
ORDER BY total_revenue DESC;

--  SQL Query to Extract Insights
SELECT
    billing_country,
    COUNT(DISTINCT customer_id) AS total_customers,
    SUM(total) / COUNT(DISTINCT customer_id) AS avg_spent_per_customer,
    SUM(invoice_line.quantity) / COUNT(DISTINCT customer_id) AS avg_tracks_per_customer
FROM invoice
JOIN invoice_line ON invoice.invoice_id = invoice_line.invoice_id
GROUP BY billing_country;

SELECT customer.customer_id, customer.first_name, customer.last_name, track.name AS top_track, SUM(invoice_line.quantity) AS track_sales
FROM customer
JOIN invoice ON customer.customer_id = invoice.customer_id
JOIN invoice_line ON invoice.invoice_id = invoice_line.invoice_id
JOIN track ON invoice_line.track_id = track.track_id
GROUP BY customer.customer_id, customer.first_name, customer.last_name, track.name
ORDER BY customer.customer_id, track_sales DESC;


