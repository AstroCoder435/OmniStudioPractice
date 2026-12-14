public with sharing class ApplicationFormTriggerHandler {
    private static final String SF86_RECORD_TYPE = 'SF_86_Form';
    private static final String BICF_RECORD_TYPE = 'Basic_Information_Collection_Form';
    private static final String ALLOW_BICF_DELETE_PERMISSION = 'SF86_Allow_BICF_Delete';

    @TestVisible
    static SF86ApplicationFormDeletionServicePort deletionService = new SF86AppFormDelServiceAdapter();

    @TestVisible
    static Boolean isBeforeDeletRunning = false;

    @TestVisible
    public static Boolean bypassSafeDeleteAction = false;

    public static void beforeDelete(List<ApplicationForm> oldRecords) {
        if (oldRecords == null || oldRecords.isEmpty()) {
            return;
        }

        // 1. Guardrail: Always block BICF deletion if user lacks SF86_Allow_BICF_Delete (cannot be bypassed)
        if (blockUnauthorizedBicfDeletes(oldRecords)) {
            return;
        }

        if (bypassSafeDeleteAction) {
            return;
        }
        if (isBeforeDeletRunning) {
            return;
        }

        Map<String, Schema.RecordTypeInfo> rtInfoByDevName = Schema.SObjectType.ApplicationForm
            .getRecordTypeInfosByDeveloperName();

        Set<Id> inScopeRecordTypeIds = new Set<Id>();
        if (rtInfoByDevName.containsKey(SF86_RECORD_TYPE)) {
            inScopeRecordTypeIds.add(rtInfoByDevName.get(SF86_RECORD_TYPE).getRecordTypeId());
        }
        if (rtInfoByDevName.containsKey(BICF_RECORD_TYPE)) {
            inScopeRecordTypeIds.add(rtInfoByDevName.get(BICF_RECORD_TYPE).getRecordTypeId());
        }

        if (inScopeRecordTypeIds.isEmpty()) {
            return;
        }

        List<ApplicationForm> inScopeForms = new List<ApplicationForm>();
        for (ApplicationForm formRecord : oldRecords) {
            if (formRecord.RecordTypeId != null && inScopeRecordTypeIds.contains(formRecord.RecordTypeId)) {
                inScopeForms.add(formRecord);
            }
        }
        if (inScopeForms.isEmpty()) {
            return;
        }

        isBeforeDeletRunning = true;
        try {
            deletionService.deleteAssociatedRecords(inScopeForms);
        } catch (Exception ex) {
            for (ApplicationForm inScopeForm : inScopeForms) {
                inScopeForm.addError(Label.Sf86_Application_Form_Delete_Failure);
            }
        } finally {
            isBeforeDeletRunning = false;
        }
    }

    /**
     * Blocks deletion of Basic Information Collection Form (BICF) records if the running user
     * does not have the SF86_Allow_BICF_Delete custom permission.
     * Returns true if all records in the batch were blocked so cascade deletion is skipped.
     */
    private static Boolean blockUnauthorizedBicfDeletes(List<ApplicationForm> oldRecords) {
        if (FeatureManagement.checkPermission(ALLOW_BICF_DELETE_PERMISSION)) {
            return false;
        }

        Schema.RecordTypeInfo bicfRtInfo = Schema.SObjectType.ApplicationForm
            .getRecordTypeInfosByDeveloperName()
            .get(BICF_RECORD_TYPE);

        if (bicfRtInfo == null) {
            return false;
        }

        Id bicfRecordTypeId = bicfRtInfo.getRecordTypeId();
        Integer blockedCount = 0;

        for (ApplicationForm formRecord : oldRecords) {
            if (formRecord.RecordTypeId == bicfRecordTypeId) {
                formRecord.addError('You do not have permission to delete Basic Information Collection Form (BICF) records.');
                blockedCount++;
            }
        }

        return blockedCount == oldRecords.size();
    }
}
