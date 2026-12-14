package com.hospital.crm.followup.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/**
 * 随访计划：按事件类型触发，偏移天数决定计划随访时间；
 * 同一计划同一事件键只生成一个任务（数据库唯一索引兜底）。
 * department_codes / disease_codes 为方案适用条件（空数组=不限），
 * 触发时按事件 payload 的科室/病种宽松匹配决定是否建单。
 */
@Entity
@Table(name = "crm_followup_plan")
public class FollowupPlan {

    @Id
    private UUID id;

    @Column(name = "plan_no", nullable = false, length = 40)
    private String planNo;

    @Column(name = "plan_name", nullable = false, length = 120)
    private String planName;

    @Column(name = "category_code", nullable = false, length = 40)
    private String categoryCode;

    @Column(name = "template_code", nullable = false, length = 40)
    private String templateCode;

    @Column(name = "trigger_type", nullable = false, length = 40)
    private String triggerType;

    @Column(name = "offset_days", nullable = false)
    private int offsetDays;

    @Column(nullable = false, length = 24)
    private String channel = "phone";

    @Column(name = "default_assignee_id")
    private UUID defaultAssigneeId;

    @Column(nullable = false, length = 20)
    private String status = "active";

    @Column(length = 500)
    private String description;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(name = "department_codes", nullable = false)
    private List<String> departmentCodes = new ArrayList<>();

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(name = "disease_codes", nullable = false)
    private List<String> diseaseCodes = new ArrayList<>();

    @Column(nullable = false)
    private int priority;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @PrePersist
    void onCreate() {
        if (id == null) {
            id = UUID.randomUUID();
        }
        Instant now = Instant.now();
        createdAt = now;
        updatedAt = now;
    }

    @PreUpdate
    void onUpdate() {
        updatedAt = Instant.now();
    }

    public UUID getId() {
        return id;
    }

    public String getPlanNo() {
        return planNo;
    }

    public void setPlanNo(String planNo) {
        this.planNo = planNo;
    }

    public String getPlanName() {
        return planName;
    }

    public void setPlanName(String planName) {
        this.planName = planName;
    }

    public String getCategoryCode() {
        return categoryCode;
    }

    public void setCategoryCode(String categoryCode) {
        this.categoryCode = categoryCode;
    }

    public String getTemplateCode() {
        return templateCode;
    }

    public void setTemplateCode(String templateCode) {
        this.templateCode = templateCode;
    }

    public String getTriggerType() {
        return triggerType;
    }

    public void setTriggerType(String triggerType) {
        this.triggerType = triggerType;
    }

    public int getOffsetDays() {
        return offsetDays;
    }

    public void setOffsetDays(int offsetDays) {
        this.offsetDays = offsetDays;
    }

    public String getChannel() {
        return channel;
    }

    public void setChannel(String channel) {
        this.channel = channel;
    }

    public UUID getDefaultAssigneeId() {
        return defaultAssigneeId;
    }

    public void setDefaultAssigneeId(UUID defaultAssigneeId) {
        this.defaultAssigneeId = defaultAssigneeId;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public List<String> getDepartmentCodes() {
        return departmentCodes;
    }

    public void setDepartmentCodes(List<String> departmentCodes) {
        this.departmentCodes = departmentCodes == null ? new ArrayList<>() : departmentCodes;
    }

    public List<String> getDiseaseCodes() {
        return diseaseCodes;
    }

    public void setDiseaseCodes(List<String> diseaseCodes) {
        this.diseaseCodes = diseaseCodes == null ? new ArrayList<>() : diseaseCodes;
    }

    public int getPriority() {
        return priority;
    }

    public void setPriority(int priority) {
        this.priority = priority;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }
}
