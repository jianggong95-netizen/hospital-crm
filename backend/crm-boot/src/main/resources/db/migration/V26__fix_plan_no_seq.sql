-- V21/V25 种子以显式 plan_no 插入，未推进 crm_followup_plan_no_seq，
-- 导致 API 新建计划取号撞唯一约束。此处把序列对齐到现有最大编号。
SELECT setval('crm_followup_plan_no_seq',
              (SELECT COALESCE(MAX(CAST(SUBSTRING(plan_no FROM 3) AS BIGINT)), 100000)
                 FROM crm_followup_plan));
