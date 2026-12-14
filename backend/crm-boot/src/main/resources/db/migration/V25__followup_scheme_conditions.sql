-- =====================================================================
-- CRM-013 回访方案：计划适用条件 + 骨科/中医科/内科三病种随访方案种子
-- 说明：crm_followup_plan 增加 department_codes / disease_codes / priority，
--       事件触发时按 payload 的科室（department/departmentCode）与病种
--       （disease/diseaseCode/diagnosis）对计划适用条件做宽松匹配
--       （编码为空=不限；否则相等或互为包含即命中，忽略大小写）。
-- 科室编码约定：骨科=ORTHO、中医科=TCM、内科=INTERNAL
-- 病种编码约定：
--   骨科：fracture_postop 骨折术后、lumbar_disc 腰椎间盘突出、joint_replacement 关节置换
--   中医科：spleen_deficiency 脾胃虚弱、neck_stiff 颈肩腰腿痛、insomnia 失眠调理
--   内科：hypertension 高血压、diabetes 糖尿病、copd 慢阻肺
--   （骨健康体检另用 osteoporosis 骨质疏松）
-- =====================================================================

-- 1) 计划表增加适用条件列（存量行由 DEFAULT 保证合法：不限科室/病种、优先级 0）
ALTER TABLE crm_followup_plan ADD COLUMN IF NOT EXISTS department_codes JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE crm_followup_plan ADD COLUMN IF NOT EXISTS disease_codes JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE crm_followup_plan ADD COLUMN IF NOT EXISTS priority INTEGER NOT NULL DEFAULT 0;

-- 2) 种子：三病种随访分类（sort_no 60+，visit_type 对应五大板块）
INSERT INTO crm_followup_category (category_code, category_name, description, visit_type, sort_no)
VALUES
  ('ORTHO_OP_VISIT',      '骨科门诊随访',       '骨科门诊复诊与用药效果随访，适用科室编码 ORTHO（骨科）', 'OUTPATIENT', 61),
  ('ORTHO_OP_FUNCTION',   '骨科术后功能随访',   '骨科手术后肢体/关节功能恢复随访，适用科室编码 ORTHO（骨科）', 'SURGERY', 62),
  ('ORTHO_INP_DISCHARGE', '骨科出院随访',       '骨科出院后恢复与康复指导随访，适用科室编码 ORTHO（骨科）', 'INPATIENT', 63),
  ('ORTHO_EXAM_BONE',     '骨科骨健康随访',     '骨密度/骨质疏松复查提醒随访，适用科室编码 ORTHO（骨科）', 'EXAM', 64),
  ('TCM_OP_MEDICATION',   '中医用药调护随访',   '中药汤剂服药依从与不良反应随访，适用科室编码 TCM（中医科）', 'OUTPATIENT', 65),
  ('TCM_OP_REGULATE',     '中医调理周期随访',   '中医调理周期效果评估随访，适用科室编码 TCM（中医科）', 'OUTPATIENT', 66),
  ('TCM_INP_DISCHARGE',   '中医住院出院随访',   '中医住院出院后用药与生活调护随访，适用科室编码 TCM（中医科）', 'INPATIENT', 67),
  ('TCM_EXAM_CONSTITUTION','中医体质随访',      '体质辨识与调理效果随访，适用科室编码 TCM（中医科）', 'EXAM', 68),
  ('TCM_SURG_CARE',       '中医围手术期随访',   '围手术期中医辅助恢复随访，适用科室编码 TCM（中医科）', 'SURGERY', 69),
  ('INTER_OP_MEDICATION', '内科用药随访',       '内科慢病服药依从与自测指标随访，适用科室编码 INTERNAL（内科）', 'OUTPATIENT', 70),
  ('INTER_OP_RECHECK',    '内科复诊复查随访',   '内科复诊与指标复查提醒随访，适用科室编码 INTERNAL（内科）', 'OUTPATIENT', 71),
  ('INTER_INP_DISCHARGE', '内科出院随访',       '内科出院后病情稳定与用药随访，适用科室编码 INTERNAL（内科）', 'INPATIENT', 72),
  ('INTER_EXAM_CHRONIC',  '内科慢病体检随访',   '体检慢病指标复查与干预随访，适用科室编码 INTERNAL（内科）', 'EXAM', 73),
  ('INTER_SURG_CARE',     '内科术后随访',       '内科患者手术后恢复与慢病用药随访，适用科室编码 INTERNAL（内科）', 'SURGERY', 74)
ON CONFLICT (category_code) DO NOTHING;

-- 3) 种子：各分类随访模板（问题清单 + 风险规则，写法与 V13/V21 一致）
INSERT INTO crm_followup_template (template_code, category_code, template_name, channel, questions, risk_rules, description)
VALUES
  ('TPL_ORTHO_OP_VISIT', 'ORTHO_OP_VISIT', '骨科门诊复诊随访', 'phone',
   '[{"code":"symptom","label":"症状较上次就诊变化","options":["好转","无变化","加重"]},{"code":"medication","label":"是否按医嘱服药","options":["是","否"]},{"code":"revisitBooked","label":"是否已预约复诊","options":["是","否"]},{"code":"functionAid","label":"是否需要功能锻炼指导","options":["否","是"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"symptom","values":["加重"]}],"mediumRisk":[{"questionCode":"medication","values":["否"]},{"questionCode":"revisitBooked","values":["否"]}],"requiresHuman":true}'::jsonb,
   '骨科门诊复诊与症状变化电话随访'),
  ('TPL_ORTHO_FUNCTION', 'ORTHO_OP_FUNCTION', '骨科术后功能随访', 'phone',
   '[{"code":"jointMotion","label":"关节活动度恢复","options":["良好","一般","受限"]},{"code":"painScore","label":"疼痛评分","options":["无","轻度","中度","重度"]},{"code":"wound","label":"伤口情况","options":["愈合良好","渗液","红肿"]},{"code":"rehabGuide","label":"是否需要康复指导","options":["否","是"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"wound","values":["渗液","红肿"]},{"questionCode":"painScore","values":["重度"]},{"questionCode":"jointMotion","values":["受限"]}],"mediumRisk":[{"questionCode":"painScore","values":["中度"]},{"questionCode":"rehabGuide","values":["是"]}],"requiresHuman":true}'::jsonb,
   '骨科术后关节活动度/疼痛/伤口功能随访'),
  ('TPL_ORTHO_DISCHARGE', 'ORTHO_INP_DISCHARGE', '骨科出院随访', 'phone',
   '[{"code":"recovery","label":"整体恢复情况","options":["良好","一般","较差"]},{"code":"pain","label":"疼痛程度","options":["无","轻度","中重度"]},{"code":"weightBearing","label":"负重活动是否遵医嘱","options":["是","否"]},{"code":"rehabTraining","label":"是否在进行康复训练","options":["是","否"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"recovery","values":["较差"]},{"questionCode":"pain","values":["中重度"]}],"mediumRisk":[{"questionCode":"weightBearing","values":["否"]},{"questionCode":"rehabTraining","values":["否"]}],"requiresHuman":true}'::jsonb,
   '骨科出院后恢复与康复依从性随访'),
  ('TPL_ORTHO_BONE_EXAM', 'ORTHO_EXAM_BONE', '骨科骨健康随访', 'phone',
   '[{"code":"resultKnown","label":"是否知晓骨密度结果","options":["是","否"]},{"code":"calciumVitD","label":"是否规律补钙及维生素D","options":["是","否"]},{"code":"fallRisk","label":"近3月有无跌倒","options":["无","有"]},{"code":"recheckBooked","label":"是否已预约复查","options":["是","否"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"fallRisk","values":["有"]}],"mediumRisk":[{"questionCode":"resultKnown","values":["否"]},{"questionCode":"calciumVitD","values":["否"]},{"questionCode":"recheckBooked","values":["否"]}],"requiresHuman":true}'::jsonb,
   '骨密度异常/骨质疏松复查提醒随访'),
  ('TPL_TCM_MEDICATION', 'TCM_OP_MEDICATION', '中医用药调护随访', 'phone',
   '[{"code":"adherence","label":"中药服药依从","options":["按时服药","偶有漏服","经常漏服","已停药"]},{"code":"giReaction","label":"胃肠反应","options":["无","轻微","明显"]},{"code":"symptomImprove","label":"症状改善情况","options":["明显改善","好转","无变化","加重"]},{"code":"dietGuide","label":"是否需要饮食调护指导","options":["否","是"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"adherence","values":["已停药"]},{"questionCode":"symptomImprove","values":["加重"]}],"mediumRisk":[{"questionCode":"giReaction","values":["明显"]},{"questionCode":"adherence","values":["经常漏服"]}],"requiresHuman":true}'::jsonb,
   '中药汤剂服药依从与胃肠反应随访'),
  ('TPL_TCM_REGULATE', 'TCM_OP_REGULATE', '中医调理周期随访', 'phone',
   '[{"code":"symptom","label":"主要症状变化","options":["明显改善","好转","无改善","加重"]},{"code":"sleep","label":"睡眠质量","options":["改善","一般","变差"]},{"code":"fatigue","label":"疲乏感","options":["无","偶有","持续"]},{"code":"nextCourse","label":"是否继续下一疗程调理","options":["是","否","待定"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"symptom","values":["加重"]}],"mediumRisk":[{"questionCode":"symptom","values":["无改善"]},{"questionCode":"fatigue","values":["持续"]},{"questionCode":"nextCourse","values":["否"]}],"requiresHuman":true}'::jsonb,
   '中医周期调理效果评估随访'),
  ('TPL_TCM_DISCHARGE', 'TCM_INP_DISCHARGE', '中医住院出院随访', 'phone',
   '[{"code":"condition","label":"出院后整体状态","options":["稳定","一般","较差"]},{"code":"medication","label":"出院医嘱中药执行情况","options":["按医嘱","部分执行","未执行"]},{"code":"relapse","label":"症状是否反复","options":["无","有"]},{"code":"revisitBooked","label":"是否已预约中医门诊复诊","options":["是","否"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"condition","values":["较差"]},{"questionCode":"relapse","values":["有"]}],"mediumRisk":[{"questionCode":"medication","values":["未执行"]},{"questionCode":"revisitBooked","values":["否"]}],"requiresHuman":true}'::jsonb,
   '中医住院出院后调护与复诊随访'),
  ('TPL_TCM_CONSTITUTION', 'TCM_EXAM_CONSTITUTION', '中医体质随访', 'h5',
   '[{"code":"constitutionChange","label":"调理后体质变化","options":["改善","无变化","加重"]},{"code":"planFollow","label":"是否按调理方案执行","options":["是","部分","否"]},{"code":"seasonalGuide","label":"是否需要起居饮食指导","options":["否","是"]},{"code":"reAssess","label":"是否愿意复评体质","options":["是","否"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"constitutionChange","values":["加重"]}],"mediumRisk":[{"questionCode":"planFollow","values":["否"]},{"questionCode":"reAssess","values":["否"]}],"requiresHuman":false}'::jsonb,
   '体检体质辨识后的调理效果问卷随访'),
  ('TPL_TCM_SURG_CARE', 'TCM_SURG_CARE', '中医围手术期调护随访', 'phone',
   '[{"code":"recovery","label":"术后恢复情况","options":["顺利","一般","异常"]},{"code":"painTolerable","label":"疼痛是否可耐受","options":["可耐受","需处理"]},{"code":"tcmAid","label":"是否配合中医辅助调理","options":["是","否"]},{"code":"dietStool","label":"饮食与二便情况","options":["正常","异常"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"recovery","values":["异常"]}],"mediumRisk":[{"questionCode":"painTolerable","values":["需处理"]},{"questionCode":"dietStool","values":["异常"]}],"requiresHuman":true}'::jsonb,
   '围手术期中医辅助恢复随访'),
  ('TPL_INTER_MEDICATION', 'INTER_OP_MEDICATION', '内科慢病用药随访', 'phone',
   '[{"code":"bpSelfTest","label":"血压自测情况","options":["正常","偏高","偏低","未测"]},{"code":"glucoseSelfTest","label":"血糖自测情况","options":["正常","偏高","未测"]},{"code":"missedDose","label":"近一周漏服药情况","options":["无","偶有","经常"]},{"code":"discomfort","label":"有无不适症状","options":["无","轻微","明显"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"discomfort","values":["明显"]},{"questionCode":"bpSelfTest","values":["偏高","偏低"]},{"questionCode":"glucoseSelfTest","values":["偏高"]}],"mediumRisk":[{"questionCode":"missedDose","values":["经常"]},{"questionCode":"bpSelfTest","values":["未测"]},{"questionCode":"glucoseSelfTest","values":["未测"]}],"requiresHuman":true}'::jsonb,
   '内科慢病血压血糖自测与服药依从随访'),
  ('TPL_INTER_RECHECK', 'INTER_OP_RECHECK', '内科复诊复查随访', 'phone',
   '[{"code":"recheckDone","label":"是否已完成计划复查","options":["已复查","未复查"]},{"code":"indicatorTrend","label":"血压血糖血脂指标","options":["平稳","波动","未监测"]},{"code":"symptom","label":"有无不适症状","options":["无","有"]},{"code":"revisitBooked","label":"是否已预约复诊","options":["是","否"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"symptom","values":["有"]},{"questionCode":"indicatorTrend","values":["波动"]}],"mediumRisk":[{"questionCode":"recheckDone","values":["未复查"]},{"questionCode":"revisitBooked","values":["否"]}],"requiresHuman":true}'::jsonb,
   '内科复诊与指标复查提醒随访'),
  ('TPL_INTER_DISCHARGE', 'INTER_INP_DISCHARGE', '内科出院随访', 'phone',
   '[{"code":"conditionStable","label":"病情是否稳定","options":["稳定","偶有波动","不稳定"]},{"code":"medication","label":"出院带药服用情况","options":["按时","偶有漏服","未服"]},{"code":"symptom","label":"有无不适症状","options":["无","有"]},{"code":"revisitBooked","label":"是否按医嘱复诊","options":["是","否"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"conditionStable","values":["不稳定"]},{"questionCode":"symptom","values":["有"]}],"mediumRisk":[{"questionCode":"medication","values":["未服"]},{"questionCode":"revisitBooked","values":["否"]}],"requiresHuman":true}'::jsonb,
   '内科出院后病情与用药随访'),
  ('TPL_INTER_CHRONIC', 'INTER_EXAM_CHRONIC', '内科慢病体检随访', 'phone',
   '[{"code":"indicatorChange","label":"体检相关指标变化","options":["好转","无变化","加重"]},{"code":"controlStatus","label":"血压血糖控制","options":["达标","未达标","未监测"]},{"code":"lifestyle","label":"生活方式干预执行","options":["良好","一般","差"]},{"code":"visitPlan","label":"是否计划就诊管理","options":["是","否"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"indicatorChange","values":["加重"]},{"questionCode":"controlStatus","values":["未达标"]}],"mediumRisk":[{"questionCode":"visitPlan","values":["否"]},{"questionCode":"lifestyle","values":["差"]}],"requiresHuman":true}'::jsonb,
   '体检慢病指标复查与干预随访'),
  ('TPL_INTER_SURG_CARE', 'INTER_SURG_CARE', '内科术后随访', 'phone',
   '[{"code":"vitals","label":"居家生命体征","options":["平稳","偶有波动","不稳定"]},{"code":"complicationSign","label":"有无并发症迹象","options":["无","有"]},{"code":"chronicMedication","label":"慢病用药是否恢复","options":["已恢复","部分恢复","未恢复"]},{"code":"revisitBooked","label":"是否已预约术后复诊","options":["是","否"]}]'::jsonb,
   '{"highRisk":[{"questionCode":"complicationSign","values":["有"]},{"questionCode":"vitals","values":["不稳定"]}],"mediumRisk":[{"questionCode":"chronicMedication","values":["未恢复"]},{"questionCode":"revisitBooked","values":["否"]}],"requiresHuman":true}'::jsonb,
   '内科患者手术后恢复与慢病用药随访')
ON CONFLICT (template_code) DO NOTHING;

-- 4) 种子：三病种回访方案（priority 10=病种专病计划在前，20=科室通用计划）
INSERT INTO crm_followup_plan (plan_no, plan_name, category_code, template_code, trigger_type, offset_days, channel, description, department_codes, disease_codes, priority)
VALUES
  ('FP200001', '骨折术后功能随访', 'ORTHO_OP_FUNCTION', 'TPL_ORTHO_FUNCTION', 'HIS_SURGERY', 3, 'phone',
   '骨折术后第 3 天关节活动度/疼痛/伤口随访；适用科室 ORTHO（骨科），病种 fracture_postop（骨折术后）',
   '["ORTHO"]'::jsonb, '["fracture_postop"]'::jsonb, 10),
  ('FP200002', '关节置换术后随访', 'ORTHO_OP_FUNCTION', 'TPL_ORTHO_FUNCTION', 'HIS_SURGERY', 7, 'phone',
   '关节置换术后第 7 天功能恢复随访；适用科室 ORTHO（骨科），病种 joint_replacement（关节置换）',
   '["ORTHO"]'::jsonb, '["joint_replacement"]'::jsonb, 10),
  ('FP200003', '腰椎术后随访', 'ORTHO_OP_FUNCTION', 'TPL_ORTHO_FUNCTION', 'HIS_SURGERY', 14, 'phone',
   '腰椎手术后第 14 天神经症状与活动度随访；适用科室 ORTHO（骨科），病种 lumbar_disc（腰椎间盘突出）',
   '["ORTHO"]'::jsonb, '["lumbar_disc"]'::jsonb, 10),
  ('FP200004', '骨科门诊复诊提醒', 'ORTHO_OP_VISIT', 'TPL_ORTHO_OP_VISIT', 'HIS_OUTPATIENT_VISIT', 7, 'phone',
   '骨科门诊就诊后第 7 天复诊与症状变化随访；适用科室 ORTHO（骨科），不限病种',
   '["ORTHO"]'::jsonb, '[]'::jsonb, 20),
  ('FP200005', '骨科出院随访', 'ORTHO_INP_DISCHARGE', 'TPL_ORTHO_DISCHARGE', 'HIS_DISCHARGE', 5, 'phone',
   '骨科出院后第 5 天恢复与康复依从随访；适用科室 ORTHO（骨科），不限病种',
   '["ORTHO"]'::jsonb, '[]'::jsonb, 20),
  ('FP200006', '骨健康复查提醒', 'ORTHO_EXAM_BONE', 'TPL_ORTHO_BONE_EXAM', 'HIS_EXAM_REPORT', 30, 'phone',
   '体检报告后第 30 天骨密度复查提醒随访；适用科室 ORTHO（骨科），病种 osteoporosis（骨质疏松）/lumbar_disc（腰椎间盘突出）',
   '["ORTHO"]'::jsonb, '["osteoporosis","lumbar_disc"]'::jsonb, 20),
  ('FP200011', '中医门诊药后调护', 'TCM_OP_MEDICATION', 'TPL_TCM_MEDICATION', 'HIS_OUTPATIENT_VISIT', 3, 'phone',
   '中医门诊开方后第 3 天服药依从与胃肠反应随访；适用科室 TCM（中医科），病种 spleen_deficiency（脾胃虚弱）/insomnia（失眠调理）/neck_stiff（颈肩腰腿痛）',
   '["TCM"]'::jsonb, '["spleen_deficiency","insomnia","neck_stiff"]'::jsonb, 10),
  ('FP200012', '中医调理周期随访', 'TCM_OP_REGULATE', 'TPL_TCM_REGULATE', 'HIS_OUTPATIENT_VISIT', 14, 'phone',
   '中医门诊后第 14 天调理周期效果随访；适用科室 TCM（中医科），不限病种',
   '["TCM"]'::jsonb, '[]'::jsonb, 20),
  ('FP200013', '中医住院出院随访', 'TCM_INP_DISCHARGE', 'TPL_TCM_DISCHARGE', 'HIS_DISCHARGE', 7, 'phone',
   '中医住院出院后第 7 天中药执行与复诊随访；适用科室 TCM（中医科），不限病种',
   '["TCM"]'::jsonb, '[]'::jsonb, 20),
  ('FP200014', '中医体质随访', 'TCM_EXAM_CONSTITUTION', 'TPL_TCM_CONSTITUTION', 'HIS_EXAM_REPORT', 60, 'h5',
   '体检体质辨识后第 60 天调理效果问卷随访；适用科室 TCM（中医科），不限病种',
   '["TCM"]'::jsonb, '[]'::jsonb, 20),
  ('FP200015', '中医围手术期调护', 'TCM_SURG_CARE', 'TPL_TCM_SURG_CARE', 'HIS_SURGERY', 2, 'phone',
   '手术后第 2 天中医辅助恢复调护随访；适用科室 TCM（中医科），不限病种',
   '["TCM"]'::jsonb, '[]'::jsonb, 20),
  ('FP200021', '内科慢病用药随访', 'INTER_OP_MEDICATION', 'TPL_INTER_MEDICATION', 'HIS_OUTPATIENT_VISIT', 7, 'phone',
   '内科门诊后第 7 天血压血糖自测与服药随访；适用科室 INTERNAL（内科），病种 hypertension（高血压）/diabetes（糖尿病）/copd（慢阻肺）',
   '["INTERNAL"]'::jsonb, '["hypertension","diabetes","copd"]'::jsonb, 10),
  ('FP200022', '内科复诊复查提醒', 'INTER_OP_RECHECK', 'TPL_INTER_RECHECK', 'HIS_OUTPATIENT_VISIT', 30, 'phone',
   '内科门诊后第 30 天复诊与指标复查提醒随访；适用科室 INTERNAL（内科），不限病种',
   '["INTERNAL"]'::jsonb, '[]'::jsonb, 20),
  ('FP200023', '内科出院随访', 'INTER_INP_DISCHARGE', 'TPL_INTER_DISCHARGE', 'HIS_DISCHARGE', 7, 'phone',
   '内科出院后第 7 天病情稳定与用药随访；适用科室 INTERNAL（内科），不限病种',
   '["INTERNAL"]'::jsonb, '[]'::jsonb, 20),
  ('FP200024', '内科慢病体检随访', 'INTER_EXAM_CHRONIC', 'TPL_INTER_CHRONIC', 'HIS_EXAM_REPORT', 90, 'phone',
   '体检报告后第 90 天慢病指标复查干预随访；适用科室 INTERNAL（内科），病种 hypertension（高血压）/diabetes（糖尿病）',
   '["INTERNAL"]'::jsonb, '["hypertension","diabetes"]'::jsonb, 10),
  ('FP200025', '内科术后随访', 'INTER_SURG_CARE', 'TPL_INTER_SURG_CARE', 'HIS_SURGERY', 3, 'phone',
   '手术后第 3 天生命体征与慢病用药恢复随访；适用科室 INTERNAL（内科），不限病种',
   '["INTERNAL"]'::jsonb, '[]'::jsonb, 20)
ON CONFLICT (plan_no) DO NOTHING;
