

-- DATA CLEANING
CREATE VIEW cars_clean AS 
SELECT year,
	UPPER(TRIM(make)) AS make,
    UPPER(TRIM(model)) AS model,
    UPPER(TRIM(state)) AS state,
    TRIM(seller)   		AS seller,
    body, 
    `condition`,
    odometer, mmr, sellingprice, saledate
 FROM car_prices
 WHERE sellingprice> 0
 AND mmr > 0
 AND odometer IS NOT NULL;
 
 -- Which makes and models should we stock more of because they sell above market value?
 
 SELECT make, model,
 COUNT(*) AS car_sold, 
 ROUND(AVG(sellingprice - mmr), 0) AS avg_over_market
 FROM cars_clean
GROUP BY make, model
HAVING COUNT(*) >= 100
ORDER BY avg_over_market DESC
LIMIT 15;

-- At what mileage does resale value drop fastest ? 

SELECT CASE WHEN odometer < 30000  THEN '1: under 30k'
            WHEN odometer < 80000  THEN '2: 30k-80k'
            WHEN odometer < 150000 THEN '3: 80k-150k'
            ELSE '4: 150k+' END AS mileage_bucket,
       COUNT(*) AS cars,
       ROUND(AVG(sellingprice), 0) AS avg_price
FROM cars_clean
GROUP BY mileage_bucket
ORDER BY mileage_bucket;


-- Which 2 body types sell best in each state?

SELECT seller,
       COUNT(*) AS cars_sold,
       ROUND(AVG(sellingprice - mmr), 0) AS avg_over_market,
       ROUND(AVG(sellingprice - mmr)
             - (SELECT AVG(sellingprice - mmr) FROM cars_clean), 0) AS vs_overall_avg
FROM cars_clean
GROUP BY seller
HAVING COUNT(*) >= 200
ORDER BY avg_over_market DESC
LIMIT 15;

-- Does high volume mean lower prices? (top 20 sellers by volume)
SELECT seller,
       COUNT(*) AS cars_sold,
       ROUND(AVG(sellingprice), 0) AS avg_price,
       ROUND(AVG(sellingprice - mmr), 0) AS avg_over_market,
       RANK() OVER (ORDER BY COUNT(*) DESC) AS volume_rank
FROM cars_clean
GROUP BY seller
ORDER BY volume_rank
LIMIT 20;

-- Which months have the strongest prices and volume? 
SELECT SUBSTRING(saledate, 1, 7) AS sale_month,
       COUNT(*) AS cars_sold,
       ROUND(AVG(sellingprice), 0) AS avg_price
FROM cars_clean
GROUP BY sale_month
ORDER BY sale_month;

--  How well does mmr (market estimate) predict the real selling price,
--     and which makes is it most wrong about?
SELECT make,
       COUNT(*) AS cars,
       ROUND(AVG(ABS(sellingprice - mmr)), 0) AS avg_dollar_error,
       ROUND(100 * AVG(ABS(sellingprice - mmr) / mmr), 1) AS avg_pct_error
FROM cars_clean
GROUP BY make
HAVING COUNT(*) >= 200
ORDER BY avg_pct_error DESC
LIMIT 15;

-- . How much does condition affect price for the same make and model?
SELECT CASE WHEN `condition` < 20 THEN '1: low (under 20)'
            WHEN `condition` < 35 THEN '2: medium (20-34)'
            ELSE '3: high (35+)' END AS condition_group,
       COUNT(*) AS cars,
       ROUND(AVG(sellingprice), 0) AS avg_price
FROM cars_clean
WHERE make = 'FORD' AND model = 'FUSION'
  AND `condition` IS NOT NULL
GROUP BY condition_group
ORDER BY condition_group;

-- Which states drive the most demand for each vehicle type? 
SELECT body, state, cars_sold,
       ROUND(100 * cars_sold / SUM(cars_sold) OVER (PARTITION BY body), 1) AS pct_of_body_sales
FROM (
    SELECT body, state, COUNT(*) AS cars_sold
    FROM cars_clean
    WHERE body IS NOT NULL
    GROUP BY body, state
) s
ORDER BY body, cars_sold DESC;

-- Which models sell in low volume but at high prices (scarce stock to protect)? 
SELECT make, model,
       COUNT(*) AS cars_sold,
       ROUND(AVG(sellingprice), 0) AS avg_price
FROM cars_clean
GROUP BY make, model
HAVING COUNT(*) BETWEEN 20 AND 100
ORDER BY avg_price DESC
LIMIT 15; 
