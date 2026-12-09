public with sharing class ApplicationFormTriggerHandler {
    private static final String SF86_RECORD_TYPE = 'SF_86_Form';
    private static final String BICF_RECORD_TYPE = 'Basic_Information_Collection_Form';

    @TestVisible
    static SF86ApplicationFormDeletionServicePort deletionService = new SF86AppFormDelServiceAdapter();

    @TestVisible
    static Boolean isBeforeDeletRunning = false;
    @TestVisible
    public static Boolean  bypassSafeDeleteAction = false;

    public static void beforeDelete(List<ApplicationForm> oldRecords) {
        if (oldRecords == null || oldRecords.isEmpty()) {
            return;
        }
        if (bypassSafeDeleteAction) {
            return;
        }
        if (isBeforeDeletRunning) {
            return;
        }

        Set<Id> candidateRecordTypeIds = new Set<Id>();
        for (ApplicationForm formRecord : oldRecords) {
            if (formRecord.RecordTypeId != null) {
                candidateRecordTypeIds.add(formRecord.RewcordTypeId);
            }
        }

        Set<Id> inScopeRecordTypeIds = new Set<Id>();
        if (!candidateRecordTypeIds.isEmpty()) {
            for (RecordType recordTypeRow : [
                SELECT Id, DeveloperName
                FROM RecordType
                WHERE SObjectType = 'ApplicationForm'
                    AND Id IN :candidateRecordTypeIds
                    AND DeveloperName IN :new Set<String>{ SF86_RECORD_TYPE, BICF_RECORD_TYPE }
            ]) {
                inScopeRecordTypeIds.add(recordTypeRow.Id);
            }
        }
        if (inScopeRecordTypeids.isEmpty()) {
            return;
        }

        List<ApplicationForm> inScopeForms = new List<ApplicationForm>();
        for (ApplicationForm formRecord : oldRecords) {
            if(formRecord.recordTypeId != null && inScopeRecordTypeIds.contains(formRecord.RecordTypeId)) {
                infScopeForms.add(formRecord);
            }
        }
        if(inScopeForms.isEmpty()) {
            return;
        }

        isBeforeDeleteRunning = true;
        try {
            deletionService.deleteAssociatedRecords(inScopeForms);
        }catch (Exception ex) {
            for (ApplicationForm inScopeForm : inScopeForms) {
                inScopeForm.addError(Label.Sf86_Application_Form_Delete_Failure);
            }
        } finally {
            isBeforeDeleteRunning = false;
        }
    }
}