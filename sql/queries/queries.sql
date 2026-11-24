-- 1. Weekly CTR and CPC; NULLIF prevents divide-by-zero and leaves undefined rates NULL.
SELECT c.campaign_id,c.name,date_trunc('week',d.spend_date)::date week_start,
 round(sum(d.clicks)::numeric/nullif(sum(d.impressions),0),4) ctr,
 round(sum(d.spend)/nullif(sum(d.clicks),0),2) cpc
FROM campaign c JOIN daily_ad_spend d USING(campaign_id) GROUP BY 1,2,3 ORDER BY 3,1;

-- 2. Rank campaign net revenue within each platform; attribute each order to its latest prior lead.
WITH attributed AS (SELECT o.order_id,o.status,x.campaign_id,sum(oi.qty*oi.unit_price*(1+oi.gst_rate/100)) revenue FROM orders o JOIN order_item oi USING(order_id) LEFT JOIN LATERAL (SELECT l.campaign_id FROM lead l WHERE l.customer_id=o.customer_id AND l.created_at<o.ordered_at ORDER BY l.created_at DESC,l.lead_id LIMIT 1) x ON true GROUP BY o.order_id,o.status,x.campaign_id), revenue AS (SELECT c.platform_id,c.campaign_id,c.name,sum(a.revenue) FILTER(WHERE a.status NOT IN ('cancelled','returned')) net_revenue FROM campaign c LEFT JOIN attributed a USING(campaign_id) GROUP BY 1,2,3)
SELECT p.name platform,r.name campaign,coalesce(r.net_revenue,0) net_revenue,
 dense_rank() OVER(PARTITION BY p.platform_id ORDER BY coalesce(r.net_revenue,0) DESC) revenue_rank
FROM revenue r JOIN platform p USING(platform_id);

-- 3. Count leads with a qualifying order in the following 14 days; LATERAL lets the customer/time index seek the first match.
SELECT c.name campaign,count(*) leads,
 count(*) FILTER(WHERE converted.has_order) converted_leads,
 round(100.0*count(*) FILTER(WHERE converted.has_order)/nullif(count(*),0),2) conversion_pct
FROM lead l LEFT JOIN campaign c USING(campaign_id)
LEFT JOIN LATERAL (SELECT true AS has_order FROM orders o WHERE o.customer_id=l.customer_id AND o.ordered_at>=l.created_at AND o.ordered_at<l.created_at+interval '14 days' AND o.status NOT IN ('cancelled','returned') LIMIT 1) converted ON true
GROUP BY c.name ORDER BY c.name;

-- 4. Last-touch attribution: latest customer lead timestamp strictly before order; keep unmatched orders.
SELECT o.order_id,o.ordered_at,attributed.campaign_id,coalesce(c.name,'Unattributed') attributed_campaign
FROM orders o LEFT JOIN LATERAL (SELECT l.campaign_id FROM lead l WHERE l.customer_id=o.customer_id AND l.created_at<o.ordered_at ORDER BY l.created_at DESC,l.lead_id LIMIT 1) attributed ON true LEFT JOIN campaign c USING(campaign_id);

-- 5. Dense date spine ensures zero-spend days appear; window frames compute cumulative and trailing seven calendar days.
WITH bounds AS (SELECT min(spend_date) lo,max(spend_date) hi FROM daily_ad_spend), spine AS (SELECT generate_series(lo,hi,'1 day')::date d FROM bounds), daily AS (SELECT p.platform_id,p.name platform,s.d,coalesce(sum(a.spend),0) spend FROM platform p CROSS JOIN spine s LEFT JOIN campaign c USING(platform_id) LEFT JOIN daily_ad_spend a ON a.campaign_id=c.campaign_id AND a.spend_date=s.d GROUP BY 1,2,3)
SELECT platform,d,spend,sum(spend) OVER(PARTITION BY platform_id ORDER BY d) running_spend,avg(spend) OVER(PARTITION BY platform_id ORDER BY d ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) moving_avg_7d FROM daily ORDER BY platform,d;

-- 6. Duplicate phone contacts with different source lead IDs; rank by time so the earliest is kept.
WITH ranked AS (SELECT l.lead_id,l.customer_id,l.created_at,c.phone,row_number() OVER(PARTITION BY c.phone ORDER BY l.created_at,l.lead_pk) rn FROM lead l JOIN customer c USING(customer_id) WHERE c.phone IS NOT NULL), duplicate_phones AS (SELECT c.phone FROM lead l JOIN customer c USING(customer_id) GROUP BY c.phone HAVING count(DISTINCT l.lead_id)>1)
SELECT r.phone,r.lead_id,r.created_at,CASE WHEN r.rn=1 THEN 'KEEP' ELSE 'DUPLICATE' END disposition FROM ranked r JOIN duplicate_phones d USING(phone) ORDER BY r.phone,r.rn;

-- 7. Recursive category rollup propagates each item net revenue to every ancestor.
WITH RECURSIVE item_rev AS (SELECT p.category_id,sum(oi.qty*oi.unit_price*(1+oi.gst_rate/100)) revenue FROM orders o JOIN order_item oi USING(order_id) JOIN product p USING(sku) WHERE o.status NOT IN ('cancelled','returned') GROUP BY p.category_id), tree AS (SELECT category_id,parent_id,category_id leaf_id FROM category UNION ALL SELECT parent.category_id,parent.parent_id,tree.leaf_id FROM tree JOIN category parent ON parent.category_id=tree.parent_id)
SELECT c.category_id,c.name,coalesce(sum(ir.revenue),0) net_revenue FROM tree t JOIN category c ON c.category_id=t.category_id LEFT JOIN item_rev ir ON ir.category_id=t.leaf_id GROUP BY 1,2 ORDER BY 1;

-- 8. Monthly CAC/ROAS: CAC uses spend / first-time customers; ROAS uses net sales / spend.
WITH first_order AS (SELECT customer_id,min(date_trunc('month',ordered_at)) first_month FROM orders WHERE status NOT IN ('cancelled','returned') GROUP BY customer_id), spend AS (SELECT campaign_id,date_trunc('month',spend_date) AS month_start,sum(spend) spend FROM daily_ad_spend GROUP BY 1,2), attributed AS (SELECT o.order_id,o.customer_id,date_trunc('month',o.ordered_at) AS month_start,x.campaign_id,sum(oi.qty*oi.unit_price*(1+oi.gst_rate/100)) revenue FROM orders o JOIN order_item oi USING(order_id) JOIN LATERAL (SELECT l.campaign_id FROM lead l WHERE l.customer_id=o.customer_id AND l.created_at<o.ordered_at ORDER BY l.created_at DESC LIMIT 1) x ON true WHERE o.status NOT IN ('cancelled','returned') GROUP BY 1,2,3,4), sales AS (SELECT campaign_id,month_start,sum(revenue) revenue,count(DISTINCT a.customer_id) FILTER(WHERE f.first_month=a.month_start) new_customers FROM attributed a JOIN first_order f USING(customer_id) GROUP BY 1,2)
SELECT c.name,s.month_start,s.spend,coalesce(a.revenue,0) net_revenue,round(s.spend/nullif(a.new_customers,0),2) cac,round(a.revenue/nullif(s.spend,0),2) roas FROM spend s JOIN campaign c USING(campaign_id) LEFT JOIN sales a USING(campaign_id,month_start) ORDER BY s.month_start,c.name;
