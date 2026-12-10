public with sharing class AppFormSafeDeleteController {
    private static final String RT_SF86 = 'SF_86_Form';
    private static final String RT_BICF = 'Basic_Information_Collection_Form';

    private static final String DELETE_PERMISSION = 'SF86_Delete_Application_Form_Cascade';
    private static final String ALLOW_BICF_DELETE_PERMISSION = 'Allow_BICF_Delete'; // Verify exact Custom Permission API Name

    public class SafeDeleteControllerException extends Exception {}

    public class FormOption {
        @AuraEnabled public Id formId;
        @AuraEnabled public String name;
        @AuraEnabled public String stage;
        @AuraEnabled public String recordType;
        @AuraEnabled public String subtitle;
    }

    public class ContextResponse {
        @AuraEnabled public String contextType;
        @AuraEnabled public List<FormOption> forms = new List<FormOption>();
        @AuraEnabled public String message;
    }

    public class DeleteResponse {
        @AuraEnabled public Integer requestedCount = 0;
        @AuraEnabled public Integer deletedCount = 0;
        @AuraEnabled public Integer blockedCount = 0;
        @AuraEnabled public List<String> blockedMessages = new List<String>();
    }

    /**
     * Returns allowed RecordType DeveloperNames based on the running user's Custom Permissions.
     * Recruiters get SF_86_Form only; SysAdmins with Allow_BICF_Delete get both.
     */
    private static Set<String> getAllowedRecordTypes() {
        Set<String> allowedTypes = new Set<String>();
        if (FeatureManagement.checkPermission(DELETE_PERMISSION)) {
            allowedTypes.add(RT_SF86);
            if (FeatureManagement.checkPermission(ALLOW_BICF_DELETE_PERMISSION)) {
                allowedTypes.add(RT_BICF);
            }
        }
        return allowedTypes;
    }

    @AuraEnabled(cacheable=true)
    public static ContextResponse getDeleteContext(Id contextRecordId) {
        ContextResponse response = new ContextResponse();
        if (contextRecordId == null) {
            response.message = 'Missing record context.';
            return response;
        }

        Set<String> allowedRecordTypes = getAllowedRecordTypes();
        if (allowedRecordTypes.isEmpty()) {
            response.message = 'You do not have permission to safely delete application forms.';
            return response;
        }

        Schema.SObjectType typeToken = contextRecordId.getSObjectType();

        if (typeToken == Account.SObjectType) {
            response.contextType = 'Account';
            response.forms = queryFormsByAccount(contextRecordId, allowedRecordTypes);
            if (response.forms.isEmpty()) {
                response.message = 'No eligible Application Forms found for this account.';
            } else {
                response.message = 'Select Application Forms to delete.';
            }
            return response;
        }

        if (typeToken == ApplicationForm.SObjectType) {
            response.contextType = 'ApplicationForm';
            response.forms = queryFormsByIds(new Set<Id>{ contextRecordId }, allowedRecordTypes);
            if (response.forms.isEmpty()) {
                response.message = 'This Application Form is not in scope for safe delete.';
            } else {
                response.message = 'Confirm safe delete for this Application Form.';
            }
            return response;
        }

        response.message = 'Safe delete is supported only from Account and ApplicationForm records.';
        return response;
    }

    @AuraEnabled
    public static DeleteResponse deleteApplicationForms(List<Id> applicationFormIds) {
        Set<String> allowedRecordTypes = getAllowedRecordTypes();
        if (allowedRecordTypes.isEmpty()) {
            throw new SafeDeleteControllerException('You do not have permission to safely delete application forms.');
        }

        DeleteResponse response = new DeleteResponse();
        Set<Id> targetIds = new Set<Id>();
        if (applicationFormIds != null) {
            targetIds.addAll(applicationFormIds);
        }
        if (targetIds.isEmpty()) {
            throw new SafeDeleteControllerException('Select at least one in-scope Application Form.');
        }

        response.requestedCount = targetIds.size();

        List<ApplicationForm> formsToDelete = [
            SELECT Id, AccountId, RecordTypeId, RecordType.DeveloperName
            FROM ApplicationForm
            WHERE Id IN :targetIds
                AND RecordType.DeveloperName IN :allowedRecordTypes
            WITH USER_MODE
        ];

        if (formsToDelete.isEmpty()) {
            throw new SafeDeleteControllerException('No in-scope Application Form records are visible or permitted for delete.');
        }

        try {
            SF86ApplicationFormDeletionService.deleteAssociatedRecords(formsToDelete);
        } catch (Exception ex) {
            throw new SafeDeleteControllerException(
                Label.SF86_Application_Form_Delete_Failure + ' Root cause: ' + ex.getMessage()
            );
        }

        List<Database.DeleteResult> deleteResults;
        Boolean originalBypass = ApplicationFormTriggerHandler.bypassSafeDeleteAction;
        ApplicationFormTriggerHandler.bypassSafeDeleteAction = true;
        try {
            deleteResults = Database.delete(formsToDelete, false);
        } finally {
            ApplicationFormTriggerHandler.bypassSafeDeleteAction = originalBypass;
        }

        for (Integer idx = 0; idx < deleteResults.size(); idx++) {
            Database.DeleteResult deleteResult = deleteResults[idx];
            if (deleteResult.isSuccess()) {
                response.deletedCount++;
                continue;
            }
            response.blockedCount++;
            for (Database.Error deleteError : deleteResult.getErrors()) {
                response.blockedMessages.add(
                    formsToDelete[idx].Id + ': ' + deleteError.getMessage()
                );
            }
        }
        return response;
    }

    private static List<FormOption> queryFormsByAccount(Id accountId, Set<String> allowedRecordTypes) {
        List<FormOption> options = new List<FormOption>();
        for (ApplicationForm formRow : [
            SELECT Id, Name, Stage, CreatedDate, RecordType.DeveloperName
            FROM ApplicationForm
            WHERE AccountId = :accountId
                AND RecordType.DeveloperName IN :allowedRecordTypes
            WITH USER_MODE
            ORDER BY CreatedDate DESC
        ]) {
            options.add(toOption(formRow));
        }
        return options;
    }

    private static List<FormOption> queryFormsByIds(Set<Id> formIds, Set<String> allowedRecordTypes) {
        List<FormOption> options = new List<FormOption>();
        if (formIds == null || formIds.isEmpty()) {
            return options;
        }
        for (ApplicationForm formRow : [
            SELECT Id, Name, Stage, CreatedDate, RecordType.DeveloperName
            FROM ApplicationForm
            WHERE Id IN :formIds
                AND RecordType.DeveloperName IN :allowedRecordTypes
            WITH USER_MODE
            ORDER BY CreatedDate DESC
        ]) {
            options.add(toOption(formRow));
        }
        return options;
    }

    private static FormOption toOption(ApplicationForm formRow) {
        FormOption option = new FormOption();
        option.formId = formRow.Id;
        option.name = formRow.Name;
        option.stage = formRow.Stage;
        option.recordType = formRow.RecordType.DeveloperName;
        option.subtitle = String.valueOf(formRow.RecordType.DeveloperName) + ' | Stage: ' + String.valueOf(formRow.Stage);
        return option;
    }
}

