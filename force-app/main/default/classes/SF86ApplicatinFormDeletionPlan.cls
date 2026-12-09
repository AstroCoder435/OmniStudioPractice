public with sharing class SF86ApplicatinFormDeletionPlan {
    public Map<String, List<SObject>> recordsByType { get; set; }
    public Set<Id> retainedrecordsIds { get; set; }
    public Set<Id> targetIntakeFOrmSectionIds { get; set; }

    public SF86ApplicationFormDeletionPlan() {
        recordsByType = new Map<String, List<SObject>>();
        retainedRecordIds = new Set<Id>();
        targetIntakeFormSectionids = new Set<Id>();
    }
}