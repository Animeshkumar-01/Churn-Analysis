CREATE DATABASE churn_analysis;
USE churn_analysis;

 

---     Questions --- 

-- Q.1 Which churned accounts saw usage drop by more than 50% in the 30 days before leaving, compared with the previous 30?
SELECT 
    c.account_id,
    SUM(CASE WHEN DATEDIFF(c.churn_date, f.usage_date) BETWEEN 1 AND 30 THEN f.usage_count ELSE 0 END) AS last_30_days,
    SUM(CASE WHEN DATEDIFF(c.churn_date, f.usage_date) BETWEEN 31 AND 60 THEN f.usage_count ELSE 0 END) AS prev_30_days
FROM ravenstack_churn_events c
JOIN ravenstack_subscriptions s 
    ON c.account_id = s.account_id
JOIN ravenstack_feature_usage f 
    ON s.subscription_id = f.subscription_id
GROUP BY c.account_id
HAVING prev_30_days > 0 
   AND last_30_days < (prev_30_days * 0.5);
   
-- Q.2 How do churned and retained accounts differ in response time, satisfaction score and escalation rate?
SELECT 
    a.churn_flag,
    ROUND(AVG(t.first_response_time_minutes), 2) AS avg_response_mins,
    ROUND(AVG(t.satisfaction_score), 2) AS avg_satisfaction,
    ROUND(SUM(CASE WHEN t.escalation_flag = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS escalation_rate_pct
FROM ravenstack_accounts a
JOIN ravenstack_support_tickets t 
    ON a.account_id = t.account_id
GROUP BY a.churn_flag;

-- Q.3 How do monthly churn events and refunds change over time, and which month had the sharpest rise?
SELECT 
    DATE_FORMAT(churn_date, '%Y-%m') AS churn_month,
    COUNT(churn_event_id) AS total_churns,
    SUM(refund_amount_usd) AS total_refunds
FROM ravenstack_churn_events
GROUP BY DATE_FORMAT(churn_date, '%Y-%m')
ORDER BY churn_month;

-- Q.4 Which churned accounts came back, and how many days did it take them for each churn reason?
SELECT 
    c.reason_code,
    COUNT(DISTINCT c.account_id) AS returned_accounts,
    ROUND(AVG(DATEDIFF(s.start_date, c.churn_date)), 1) AS avg_days_to_return
FROM ravenstack_churn_events c
JOIN ravenstack_subscriptions s 
    ON c.account_id = s.account_id
WHERE s.start_date > c.churn_date
GROUP BY c.reason_code
ORDER BY returned_accounts DESC;

-- Q.5 For each signup month, what percentage of accounts are still retained after 30, 60 and 90 days?
SELECT 
    DATE_FORMAT(a.signup_date, '%Y-%m') AS signup_month,
    COUNT(DISTINCT a.account_id) AS total_signups,
    ROUND(SUM(CASE WHEN c.churn_date IS NULL OR DATEDIFF(c.churn_date, a.signup_date) > 30 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS retained_30d_pct,
    ROUND(SUM(CASE WHEN c.churn_date IS NULL OR DATEDIFF(c.churn_date, a.signup_date) > 60 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS retained_60d_pct,
    ROUND(SUM(CASE WHEN c.churn_date IS NULL OR DATEDIFF(c.churn_date, a.signup_date) > 90 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS retained_90d_pct
FROM ravenstack_accounts a
LEFT JOIN ravenstack_churn_events c 
    ON a.account_id = c.account_id
GROUP BY DATE_FORMAT(a.signup_date, '%Y-%m')
ORDER BY signup_month;

-- Q.6 Which referral sources bring many customers but also have high churn rates and refunds?
SELECT 
    a.referral_source,
    COUNT(DISTINCT a.account_id) AS total_customers,
    ROUND(SUM(CASE WHEN a.churn_flag = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(DISTINCT a.account_id), 2) AS churn_rate_pct,
    COALESCE(SUM(c.refund_amount_usd), 0) AS total_refunds
FROM ravenstack_accounts a
LEFT JOIN ravenstack_churn_events c 
    ON a.account_id = c.account_id
GROUP BY a.referral_source
ORDER BY total_customers DESC, churn_rate_pct DESC;

-- Q.7 Which five features show the biggest difference in churn rate between subscriptions that use them and those that don't?
SELECT 
    f.feature_name,
    COUNT(DISTINCT f.subscription_id) AS total_users,
    ROUND(SUM(CASE WHEN s.churn_flag = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(DISTINCT s.subscription_id), 2) AS user_churn_rate_pct
FROM ravenstack_feature_usage f
JOIN ravenstack_subscriptions s 
    ON f.subscription_id = s.subscription_id
GROUP BY f.feature_name
ORDER BY user_churn_rate_pct ASC
LIMIT 5;
    
-- Q.8 Where do the accounts, subscriptions and churn events tables disagree about whether a customer has churned?
SELECT 
    a.account_id,
    a.churn_flag AS account_churned,
    s.churn_flag AS sub_churned,
    c.churn_event_id
FROM ravenstack_accounts a
LEFT JOIN ravenstack_subscriptions s 
    ON a.account_id = s.account_id
LEFT JOIN ravenstack_churn_events c 
    ON a.account_id = c.account_id
WHERE 
    (a.churn_flag = 1 AND s.churn_flag = 0)
    OR (a.churn_flag = 0 AND s.churn_flag = 1)
    OR ((a.churn_flag = 1 OR s.churn_flag = 1) AND c.churn_event_id IS NULL)
    OR (c.churn_event_id IS NOT NULL AND (a.churn_flag = 0 OR s.churn_flag = 0));


