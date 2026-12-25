-- Data Cleaning


-- 1. Accounts
ALTER TABLE ravenstack_accounts
  MODIFY signup_date DATE,
  MODIFY seats INT;

-- 2. Subscriptions
UPDATE ravenstack_subscriptions SET end_date = NULL WHERE end_date = '';

ALTER TABLE ravenstack_subscriptions
  MODIFY start_date DATE,
  MODIFY end_date DATE,
  MODIFY seats INT,
  MODIFY mrr_amount DECIMAL(12,2),
  MODIFY arr_amount DECIMAL(12,2);

-- 3. Churn events
UPDATE ravenstack_churn_events SET refund_amount_usd = NULL WHERE refund_amount_usd = '';

ALTER TABLE ravenstack_churn_events
  MODIFY churn_date DATE,
  MODIFY refund_amount_usd DECIMAL(12,2);

-- 4. Feature usage
ALTER TABLE ravenstack_feature_usage
  MODIFY usage_date DATE,
  MODIFY usage_count INT,
  MODIFY usage_duration_secs INT,
  MODIFY error_count INT;

-- 5. Support tickets

ALTER TABLE ravenstack_support_tickets
  MODIFY submitted_at DATETIME,
  MODIFY closed_at DATETIME,
  MODIFY resolution_time_hours DECIMAL(10,2),
  MODIFY first_response_time_minutes INT,
  MODIFY satisfaction_score DECIMAL(3,1);